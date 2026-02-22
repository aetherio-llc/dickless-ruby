# frozen_string_literal: true

require "net/http"
require "json"
require "uri"

module Dickless
  # Main client for the dickless.io REST API.
  #
  #   client = Dickless::Client.new(api_key: "dk_live_...")
  #   result = client.moderate_text("hello world")
  #
  class Client
    # @param api_key [String] Your dickless.io API key (starts with dk_).
    # @param base_url [String] API base URL. Defaults to https://dickless.io.
    # @param default_gateway_mode [String, nil] Optional default gateway_mode
    #   applied to every +chat+ call ("proxy" or "dedicated").
    def initialize(api_key:, base_url: "https://dickless.io", default_gateway_mode: nil)
      @api_key = api_key
      @base_url = base_url.chomp("/")
      @default_gateway_mode = default_gateway_mode
    end

    # ---- Content Moderation ----

    # Analyze text for toxicity, hate speech, violence, and other harmful content.
    #
    # @param text [String] The text to moderate.
    # @return [ModerateResponse]
    def moderate_text(text)
      data = request(:post, "/api/v1/moderate/text", body: { text: text })
      ModerateResponse.from_hash(data)
    end

    # Analyze an image for NSFW content.
    #
    # @param image [String] Base-64 encoded image data or a public URL.
    # @param format [String, nil] Optional image format hint ("png", "jpeg", "webp").
    # @return [ModerateResponse]
    def moderate_image(image, format: nil)
      payload = { image: image }
      payload[:format] = format if format
      data = request(:post, "/api/v1/moderate/image", body: payload)
      ModerateResponse.from_hash(data)
    end

    # ---- PII Redaction ----

    # Strip personally identifiable information from text.
    #
    # @param text [String] The text to redact.
    # @param entities [Array<String>, nil] Optional list of entity types to target.
    # @return [RedactResponse]
    def redact(text, entities: nil)
      payload = { text: text }
      payload[:entities] = entities if entities
      data = request(:post, "/api/v1/redact", body: payload)
      RedactResponse.from_hash(data)
    end

    # ---- AI Gateway ----

    # Send a chat completion request through the unified AI gateway.
    #
    # @param request_hash [Hash] Chat request parameters. Must include +:model+
    #   and +:messages+. May include +:provider+, +:temperature+, +:max_tokens+,
    #   +:stream+, and +:gateway_mode+.
    # @return [ChatResponse]
    def chat(request_hash)
      payload = symbolize_keys(request_hash)

      # Apply default gateway mode when the caller hasn't specified one.
      if @default_gateway_mode && !payload.key?(:gateway_mode)
        payload[:gateway_mode] = @default_gateway_mode
      end

      data = request(:post, "/api/v1/ai/chat", body: payload)
      ChatResponse.from_hash(data)
    end

    # Get the current credit balance for dedicated mode.
    #
    # @return [CreditBalance]
    def get_credit_balance
      data = request(:get, "/api/v1/ai/manage/credits/balance")
      CreditBalance.from_hash(data)
    end

    # Get credit transaction history.
    #
    # @return [Array<CreditTransaction>]
    def get_credit_transactions
      data = request(:get, "/api/v1/ai/manage/credits/transactions")
      data.map { |t| CreditTransaction.from_hash(t) }
    end

    # ---- Prompt Sanitization ----

    # Detect and neutralize prompt injection attacks.
    #
    # @param prompt [String] The prompt to analyze.
    # @param strict [Boolean] Enable strict mode for stricter detection.
    # @return [SanitizeResponse]
    def sanitize(prompt, strict: false)
      payload = { prompt: prompt }
      payload[:strict] = strict if strict
      data = request(:post, "/api/v1/sanitize", body: payload)
      SanitizeResponse.from_hash(data)
    end

    # ---- URL Shortener ----

    # Create a short URL with an optional QR code.
    #
    # @param url [String] The target URL to shorten.
    # @param custom_code [String, nil] Optional custom short code.
    # @return [ShortenResponse]
    def shorten(url, custom_code: nil)
      payload = { url: url }
      payload[:customCode] = custom_code if custom_code
      data = request(:post, "/api/v1/shorten", body: payload)
      ShortenResponse.from_hash(data)
    end

    # Get click analytics for a short URL.
    #
    # @param code [String] The short URL code.
    # @return [ShortUrlStats]
    def get_short_url_stats(code)
      data = request(:get, "/api/v1/shorten/#{code}/stats")
      ShortUrlStats.from_hash(data)
    end

    # ---- Roast ----

    # Generate an AI roast for text content.
    #
    # @param text [String] The text to roast.
    # @param type [String] Roast type: "resume", "landing_page", "code",
    #   "linkedin", or "general".
    # @param severity [String] Roast severity: "mild", "medium", or "brutal".
    # @return [RoastResponse]
    def roast(text, type: "general", severity: "brutal")
      data = request(:post, "/api/v1/roast", body: {
        text: text,
        type: type,
        severity: severity
      })
      RoastResponse.from_hash(data)
    end

    # ---- Validate ----

    # Validate a value against a given type.
    #
    # @param type [String] The validation type.
    # @param value [String] The value to validate.
    # @param deep [Boolean, nil] Optional deep validation flag.
    # @return [ValidateResponse]
    def validate(type, value, deep: nil)
      payload = { type: type, value: value }
      payload[:deep] = deep unless deep.nil?
      data = request(:post, "/api/v1/validate", body: payload)
      ValidateResponse.from_hash(data)
    end

    # ---- OCR ----

    # Extract text from an image using OCR.
    #
    # @param image [String] Base-64 encoded image data or a public URL.
    # @param format [String, nil] Optional image format hint.
    # @param language [String, nil] Optional language hint.
    # @return [OcrResponse]
    def ocr(image, format: nil, language: nil)
      payload = { image: image }
      payload[:format] = format if format
      payload[:language] = language if language
      data = request(:post, "/api/v1/ocr", body: payload)
      OcrResponse.from_hash(data)
    end

    # ---- Translate ----

    # Translate text to a target language.
    #
    # @param text [String] The text to translate.
    # @param to [String] Target language code.
    # @param from [String, nil] Optional source language code.
    # @param model [String, nil] Optional translation model.
    # @return [TranslateResponse]
    def translate(text, to:, from: nil, model: nil)
      payload = { text: text, to: to }
      payload[:from] = binding.local_variable_get(:from) if binding.local_variable_get(:from)
      payload[:model] = model if model
      data = request(:post, "/api/v1/translate", body: payload)
      TranslateResponse.from_hash(data)
    end

    # ---- Screenshot ----

    # Capture a screenshot of a web page.
    #
    # @param url [String] The URL to screenshot.
    # @param format [String, nil] Optional image format.
    # @param width [Integer, nil] Optional viewport width.
    # @param height [Integer, nil] Optional viewport height.
    # @param full_page [Boolean, nil] Optional full-page capture flag.
    # @param wait_for [String, nil] Optional CSS selector or event to wait for.
    # @return [ScreenshotResponse]
    def screenshot(url, format: nil, width: nil, height: nil, full_page: nil, wait_for: nil)
      payload = { url: url }
      payload[:format] = format if format
      payload[:width] = width if width
      payload[:height] = height if height
      payload[:fullPage] = full_page unless full_page.nil?
      payload[:waitFor] = wait_for if wait_for
      data = request(:post, "/api/v1/screenshot", body: payload)
      ScreenshotResponse.from_hash(data)
    end

    # ---- Sentiment ----

    # Analyze the sentiment of text.
    #
    # @param text [String] The text to analyze.
    # @param granularity [String, nil] Optional granularity level.
    # @return [SentimentResponse]
    def sentiment(text, granularity: nil)
      payload = { text: text }
      payload[:granularity] = granularity if granularity
      data = request(:post, "/api/v1/sentiment", body: payload)
      SentimentResponse.from_hash(data)
    end

    # ---- Summarize ----

    # Summarize text or a web page.
    #
    # @param text [String, nil] Optional text to summarize.
    # @param url [String, nil] Optional URL to summarize.
    # @param max_length [Integer, nil] Optional maximum summary length.
    # @param format [String, nil] Optional output format.
    # @return [SummarizeResponse]
    def summarize(text: nil, url: nil, max_length: nil, format: nil)
      payload = {}
      payload[:text] = text if text
      payload[:url] = url if url
      payload[:maxLength] = max_length if max_length
      payload[:format] = format if format
      data = request(:post, "/api/v1/summarize", body: payload)
      SummarizeResponse.from_hash(data)
    end

    private

    # Low-level HTTP request helper.
    #
    # @param method [Symbol] :get or :post
    # @param path [String] API path (e.g. "/api/v1/moderate/text")
    # @param body [Hash, nil] Request body (sent as JSON for POST requests)
    # @return [Hash, Array] Parsed +data+ field from the API response envelope.
    # @raise [Dickless::ApiError] when the API returns success: false.
    # @raise [Dickless::Error] on network or parsing errors.
    def request(method, path, body: nil)
      uri = URI("#{@base_url}#{path}")

      http = Net::HTTP.new(uri.host, uri.port)
      http.use_ssl = (uri.scheme == "https")

      req = case method
            when :get
              Net::HTTP::Get.new(uri)
            when :post
              Net::HTTP::Post.new(uri)
            else
              raise ArgumentError, "Unsupported HTTP method: #{method}"
            end

      req["Authorization"] = "Bearer #{@api_key}"
      req["Content-Type"]  = "application/json"
      req["Accept"]        = "application/json"

      if body && method == :post
        req.body = JSON.generate(body)
      end

      response = http.request(req)
      parsed = JSON.parse(response.body)

      unless parsed["success"]
        err = parsed["error"] || {}
        raise ApiError.new(
          err["message"] || "API request failed (HTTP #{response.code})",
          code: err["code"]
        )
      end

      parsed["data"]
    rescue JSON::ParserError => e
      raise Error.new("Failed to parse API response: #{e.message}")
    rescue Errno::ECONNREFUSED, Errno::ETIMEDOUT, Net::OpenTimeout, Net::ReadTimeout => e
      raise Error.new("Network error: #{e.message}")
    end

    # Recursively convert string keys to symbols.
    def symbolize_keys(hash)
      hash.each_with_object({}) do |(k, v), memo|
        memo[k.to_sym] = v.is_a?(Hash) ? symbolize_keys(v) : v
      end
    end
  end
end
