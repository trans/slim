require "json"

module Slim
  # Response from a generate or chat request.
  struct Response
    include JSON::Serializable

    # The generated text
    @[JSON::Field(key: "response")]
    property text : String?

    # For chat responses, the message
    property message : Message?

    # Model used
    property model : String?

    # Whether generation is complete
    property done : Bool = false

    # Token counts (when done=true)
    property prompt_eval_count : Int32?
    property eval_count : Int32?

    # Timing info in nanoseconds (when done=true)
    property total_duration : Int64?
    property load_duration : Int64?
    property prompt_eval_duration : Int64?
    property eval_duration : Int64?

    # Context for maintaining conversation state
    property context : Array(Int32)?

    def initialize(@text = nil, @done = false)
    end

    # Get the text content (from generate or chat response)
    def content : String
      text || message.try(&.content) || ""
    end

    # Tokens per second for generation
    def tokens_per_second : Float64?
      return nil unless done && eval_count && eval_duration
      return nil if eval_duration.not_nil! == 0
      eval_count.not_nil!.to_f / (eval_duration.not_nil! / 1_000_000_000.0)
    end
  end

  # Response for listing models
  struct ModelsResponse
    include JSON::Serializable

    property models : Array(ModelInfo) = [] of ModelInfo
  end

  # Information about a model
  struct ModelInfo
    include JSON::Serializable

    property name : String
    property modified_at : String?
    property size : Int64?
    property digest : String?

    @[JSON::Field(key: "details")]
    property details : ModelDetails?
  end

  # Model details
  struct ModelDetails
    include JSON::Serializable

    property format : String?
    property family : String?
    property parameter_size : String?
    property quantization_level : String?
  end
end
