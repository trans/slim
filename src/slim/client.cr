require "http/client"
require "json"

module Slim
  # HTTP client for Ollama API.
  #
  # Supports both blocking and streaming requests.
  #
  # ## Example
  #
  # ```
  # client = Slim::Client.new
  #
  # # Blocking
  # response = client.generate("llama3.2:3b", "Hello!")
  #
  # # Streaming
  # client.generate("llama3.2:3b", "Hello!") do |chunk|
  #   print chunk
  # end
  # ```
  class Client
    property host : String
    property timeout : Time::Span

    def initialize(
      @host : String = DEFAULT_HOST,
      @timeout : Time::Span = 5.minutes
    )
    end

    # Generate a completion (blocking).
    #
    # Returns the full response after generation completes.
    #
    # ## Parameters
    # - `model` - Model name (e.g., "llama3.2:3b")
    # - `prompt` - The prompt text
    # - `system` - Optional system prompt
    # - `options` - Sampling options (temperature, top_p, etc.)
    # - `context` - Context from previous generation (for conversation continuity)
    def generate(
      model : String,
      prompt : String,
      *,
      system : String? = nil,
      options : Options? = nil,
      context : Array(Int32)? = nil
    ) : Response
      body = build_generate_body(model, prompt, system, options, context, stream: false)
      response = post("/api/generate", body)
      Response.from_json(response.body)
    end

    # Generate a completion with streaming.
    #
    # Yields each text chunk as it's generated.
    # Returns the final response with stats.
    def generate(
      model : String,
      prompt : String,
      *,
      system : String? = nil,
      options : Options? = nil,
      context : Array(Int32)? = nil,
      &block : String ->
    ) : Response
      body = build_generate_body(model, prompt, system, options, context, stream: true)
      final_response = Response.new

      post_streaming("/api/generate", body) do |line|
        chunk = Response.from_json(line)
        if text = chunk.text
          yield text
        end
        final_response = chunk if chunk.done
      end

      final_response
    end

    # Chat completion (blocking).
    #
    # Uses the chat format with message history.
    def chat(
      model : String,
      messages : Array(Message),
      *,
      options : Options? = nil
    ) : Response
      body = build_chat_body(model, messages, options, stream: false)
      response = post("/api/chat", body)
      Response.from_json(response.body)
    end

    # Chat completion with streaming.
    #
    # Yields each text chunk as it's generated.
    def chat(
      model : String,
      messages : Array(Message),
      *,
      options : Options? = nil,
      &block : String ->
    ) : Response
      body = build_chat_body(model, messages, options, stream: true)
      final_response = Response.new

      post_streaming("/api/chat", body) do |line|
        chunk = Response.from_json(line)
        if msg = chunk.message
          yield msg.content
        end
        final_response = chunk if chunk.done
      end

      final_response
    end

    # List available models.
    def list_models : Array(ModelInfo)
      response = get("/api/tags")
      ModelsResponse.from_json(response.body).models
    end

    # Check if a model is available locally.
    def has_model?(name : String) : Bool
      list_models.any? { |m| m.name == name || m.name.starts_with?("#{name}:") }
    end

    # Pull a model (blocking).
    #
    # Downloads the model if not present.
    def pull(model : String) : Bool
      body = {model: model}.to_json
      response = post("/api/pull", body)
      response.success?
    end

    # Check if Ollama is reachable.
    def ping : Bool
      response = get("/")
      response.success?
    rescue
      false
    end

    # --- Private helpers ---

    private def build_generate_body(
      model : String,
      prompt : String,
      system : String?,
      options : Options?,
      context : Array(Int32)?,
      stream : Bool
    ) : String
      JSON.build do |json|
        json.object do
          json.field "model", model
          json.field "prompt", prompt
          json.field "stream", stream
          json.field "system", system if system
          json.field "context", context if context

          if opts = options
            json.field "options" do
              json.object do
                json.field "temperature", opts.temperature if opts.temperature
                json.field "top_p", opts.top_p if opts.top_p
                json.field "top_k", opts.top_k if opts.top_k
                json.field "repeat_penalty", opts.repeat_penalty if opts.repeat_penalty
                json.field "seed", opts.seed if opts.seed
                json.field "num_ctx", opts.num_ctx if opts.num_ctx
                json.field "num_predict", opts.num_predict if opts.num_predict
                json.field "stop", opts.stop if opts.stop
              end
            end
          end
        end
      end
    end

    private def build_chat_body(
      model : String,
      messages : Array(Message),
      options : Options?,
      stream : Bool
    ) : String
      JSON.build do |json|
        json.object do
          json.field "model", model
          json.field "stream", stream
          json.field "messages" do
            json.array do
              messages.each do |msg|
                json.object do
                  json.field "role", msg.role
                  json.field "content", msg.content
                end
              end
            end
          end

          if opts = options
            json.field "options" do
              json.object do
                json.field "temperature", opts.temperature if opts.temperature
                json.field "top_p", opts.top_p if opts.top_p
                json.field "top_k", opts.top_k if opts.top_k
                json.field "repeat_penalty", opts.repeat_penalty if opts.repeat_penalty
                json.field "seed", opts.seed if opts.seed
                json.field "num_ctx", opts.num_ctx if opts.num_ctx
                json.field "num_predict", opts.num_predict if opts.num_predict
                json.field "stop", opts.stop if opts.stop
              end
            end
          end
        end
      end
    end

    private def get(path : String) : HTTP::Client::Response
      uri = URI.parse(host)
      HTTP::Client.get(
        "#{host}#{path}",
        headers: HTTP::Headers{"Content-Type" => "application/json"}
      )
    end

    private def post(path : String, body : String) : HTTP::Client::Response
      uri = URI.parse(host)
      client = HTTP::Client.new(uri)
      client.read_timeout = timeout
      client.post(
        path,
        headers: HTTP::Headers{"Content-Type" => "application/json"},
        body: body
      )
    end

    private def post_streaming(path : String, body : String, &block : String ->)
      uri = URI.parse(host)
      client = HTTP::Client.new(uri)
      client.read_timeout = timeout

      client.post(
        path,
        headers: HTTP::Headers{"Content-Type" => "application/json"},
        body: body
      ) do |response|
        response.body_io.each_line do |line|
          next if line.empty?
          yield line
        end
      end
    end
  end
end
