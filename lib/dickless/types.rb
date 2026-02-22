# frozen_string_literal: true

module Dickless
  # ----- helpers -----

  # Convert a camelCase or snake_case string key to a Ruby-style snake_case symbol.
  # Examples: "overallScore" => :overall_score, "id" => :id
  def self.camelize_to_snake(str)
    str.to_s
       .gsub(/([A-Z]+)([A-Z][a-z])/, '\1_\2')
       .gsub(/([a-z\d])([A-Z])/, '\1_\2')
       .downcase
       .to_sym
  end

  # Build a .from_hash class method on a Struct that maps camelCase keys
  # to the struct's snake_case members. Accepts an optional block for
  # custom nested-object hydration.
  def self.define_from_hash(klass, &nested_block)
    klass.define_singleton_method(:from_hash) do |hash|
      return nil if hash.nil?

      mapped = {}
      hash.each do |key, value|
        snake = Dickless.camelize_to_snake(key)
        # Rename :end to :end_ since `end` is a reserved word in Ruby.
        snake = :end_ if snake == :end
        mapped[snake] = value if klass.members.include?(snake)
      end

      # Let the caller transform nested objects.
      nested_block&.call(mapped)

      klass.new(**mapped)
    end
  end

  # ----- Moderation -----

  ModerationCategory = Struct.new(:label, :confidence, :flagged, keyword_init: true)
  define_from_hash(ModerationCategory)

  ModerateResponse = Struct.new(:safe, :categories, :overall_score, keyword_init: true)
  define_from_hash(ModerateResponse) do |h|
    if h[:categories].is_a?(Array)
      h[:categories] = h[:categories].map { |c| ModerationCategory.from_hash(c) }
    end
  end

  # ----- PII Redaction -----

  RedactedEntity = Struct.new(:type, :original, :start, :end_, keyword_init: true)
  define_from_hash(RedactedEntity)

  RedactResponse = Struct.new(:redacted, :entities, :entity_count, keyword_init: true)
  define_from_hash(RedactResponse) do |h|
    if h[:entities].is_a?(Array)
      h[:entities] = h[:entities].map { |e| RedactedEntity.from_hash(e) }
    end
  end

  # ----- AI Gateway -----

  ChatMessage = Struct.new(:role, :content, keyword_init: true)
  define_from_hash(ChatMessage)

  ChatChoice = Struct.new(:message, :finish_reason, keyword_init: true)
  define_from_hash(ChatChoice) do |h|
    h[:message] = ChatMessage.from_hash(h[:message]) if h[:message].is_a?(Hash)
  end

  ChatUsage = Struct.new(:prompt_tokens, :completion_tokens, :total_tokens, keyword_init: true)
  define_from_hash(ChatUsage)

  ChatResponse = Struct.new(:id, :model, :provider, :choices, :usage, keyword_init: true)
  define_from_hash(ChatResponse) do |h|
    if h[:choices].is_a?(Array)
      h[:choices] = h[:choices].map { |c| ChatChoice.from_hash(c) }
    end
    h[:usage] = ChatUsage.from_hash(h[:usage]) if h[:usage].is_a?(Hash)
  end

  # ----- Prompt Sanitization -----

  DetectedThreat = Struct.new(:type, :pattern, :confidence, :span, keyword_init: true)
  define_from_hash(DetectedThreat)

  SanitizeResponse = Struct.new(:clean, :sanitized, :threat_score, :threats, keyword_init: true)
  define_from_hash(SanitizeResponse) do |h|
    if h[:threats].is_a?(Array)
      h[:threats] = h[:threats].map { |t| DetectedThreat.from_hash(t) }
    end
  end

  # ----- URL Shortener -----

  ShortenResponse = Struct.new(:code, :short_url, :target_url, :qr_code, keyword_init: true)
  define_from_hash(ShortenResponse)

  ShortUrlStats = Struct.new(:code, :target_url, :clicks, :created_at, keyword_init: true)
  define_from_hash(ShortUrlStats)

  # ----- Roast -----

  RoastResponse = Struct.new(:roast, :type, :severity, keyword_init: true)
  define_from_hash(RoastResponse)

  # ----- Credits -----

  CreditBalance = Struct.new(:balance_cents, :lifetime_purchased_cents, :lifetime_used_cents, :last_topped_up, keyword_init: true)
  define_from_hash(CreditBalance)

  CreditTransaction = Struct.new(
    :id, :type, :amount_cents, :balance_after_cents, :description,
    :ai_provider, :model, :tokens_used, :created_at,
    keyword_init: true
  )
  define_from_hash(CreditTransaction)

  # ----- Validate -----

  ValidateResponse = Struct.new(:valid, :errors, :warnings, keyword_init: true)
  define_from_hash(ValidateResponse)

  # ----- OCR -----

  OcrResponse = Struct.new(:text, :confidence, :language, keyword_init: true)
  define_from_hash(OcrResponse)

  # ----- Translate -----

  TranslateResponse = Struct.new(:translated, :source_language, :target_language, :model, keyword_init: true)
  define_from_hash(TranslateResponse)

  # ----- Screenshot -----

  ScreenshotResponse = Struct.new(:image, :format, :width, :height, :url, keyword_init: true)
  define_from_hash(ScreenshotResponse)

  # ----- Sentiment -----

  SentimentResponse = Struct.new(:sentiment, :score, :granularity, keyword_init: true)
  define_from_hash(SentimentResponse)

  # ----- Summarize -----

  SummarizeResponse = Struct.new(:summary, :word_count, :format, keyword_init: true)
  define_from_hash(SummarizeResponse)
end
