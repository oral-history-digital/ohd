require 'json'
require 'net/http'
require 'openssl'
require 'uri'

# Reads labels, claims, and coordinates for Wikidata entities through the
# public MediaWiki API.
class WikidataClient
  API_URL = 'https://www.wikidata.org/w/api.php'.freeze
  BATCH_SIZE = 50
  MAX_LANGUAGES = 50
  MAX_ATTEMPTS = 3
  RETRYABLE_CODES = [429, 500, 502, 503, 504].freeze
  USER_AGENT = 'ohd-umbrella-places-sync/1.0 (https://oral-history.digital)'.freeze

  # Raised when Wikidata cannot be queried successfully.
  class Error < StandardError; end

  # @param api_url [String] Wikidata API endpoint
  # @param open_timeout [Integer] connection timeout in seconds
  # @param read_timeout [Integer] response timeout in seconds
  def initialize(api_url: API_URL, open_timeout: 10, read_timeout: 30)
    @api_url = api_url
    @open_timeout = open_timeout
    @read_timeout = read_timeout
  end

  # Fetches entities with labels in the requested languages and all claims.
  #
  # @param ids [Array<String>] Wikidata QIDs
  # @param languages [Array<String>] language codes for entity labels
  # @return [Hash{String => Hash}] fetched entities keyed by Wikidata QID
  # @raise [WikidataClient::Error] if the API cannot be reached or returns an error
  def entities(ids, languages: ['en'])
    qids = Array(ids).map(&:to_s).uniq.select { |id| id.match?(/\AQ\d+\z/) }
    languages = Array(languages).map(&:to_s).reject(&:blank?).uniq.first(MAX_LANGUAGES)
    languages = ['en'] if languages.empty?

    result = {}
    qids.each_slice(BATCH_SIZE) do |batch|
      fetch_batch(batch, languages).each { |qid, entity| result[qid] = entity }
    end
    result
  end

  private

  # Requests a single batch of entities from the MediaWiki API.
  #
  # @param qids [Array<String>] Wikidata QIDs (at most BATCH_SIZE)
  # @param languages [Array<String>] label languages
  # @return [Hash{String => Hash}] raw Wikidata entity hashes
  # @raise [WikidataClient::Error] on invalid or erroneous responses
  def fetch_batch(qids, languages)
    uri = URI.parse(@api_url)
    uri.query = URI.encode_www_form(
      action: 'wbgetentities',
      ids: qids.join('|'),
      props: 'labels|claims',
      languages: languages.join('|'),
      format: 'json'
    )

    response = request(uri)
    data = JSON.parse(response.body)
    raise Error, "Wikidata API error: #{data['error'].inspect}" if data['error']
    data['entities'].is_a?(Hash) ? data['entities'] : {}
  rescue JSON::ParserError => e
    raise Error, "Invalid Wikidata response: #{e.message}"
  end

  # Performs an HTTP GET with retries for transient network and server failures.
  #
  # @param uri [URI] request URI
  # @return [Net::HTTPSuccess] successful response
  # @raise [WikidataClient::Error] if all attempts fail or the response is not successful
  def request(uri)
    attempt = 0
    loop do
      attempt += 1
      begin
        response = perform_request(uri)
        return response if response.is_a?(Net::HTTPSuccess)
        if RETRYABLE_CODES.include?(response.code.to_i) && attempt < MAX_ATTEMPTS
          sleep(attempt * 0.5)
          next
        end
        raise Error, "Wikidata API returned HTTP #{response.code}"
      rescue Timeout::Error, Errno::ECONNREFUSED, Errno::ECONNRESET, Errno::EHOSTUNREACH,
             SocketError, EOFError, OpenSSL::SSL::SSLError => e
        if attempt < MAX_ATTEMPTS
          sleep(attempt * 0.5)
          next
        end
        raise Error, "Wikidata API request failed: #{e.message}"
      end
    end
  end

  # Sends a single GET request to the Wikidata API.
  #
  # @param uri [URI] request URI
  # @return [Net::HTTPResponse] HTTP response
  def perform_request(uri)
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = uri.scheme == 'https'
    http.open_timeout = @open_timeout
    http.read_timeout = @read_timeout
    request = Net::HTTP::Get.new(uri.request_uri)
    request['User-Agent'] = USER_AGENT
    request['Accept'] = 'application/json'
    http.request(request)
  end
end
