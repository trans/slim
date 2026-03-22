module Slim
  # Sampling options for text generation.
  #
  # These are standard LLM parameters supported by most inference engines.
  # They control how the model selects the next token during generation.
  #
  # ## Common Parameters
  #
  # - `temperature` - Controls randomness. 0 = deterministic, 1 = creative
  # - `top_p` - Nucleus sampling. Consider tokens with cumulative probability p
  # - `top_k` - Only consider the k most likely tokens
  # - `repeat_penalty` - Penalize repeated tokens (reduces repetition)
  # - `seed` - Random seed for reproducible outputs
  #
  # ## Ollama-Specific Parameters
  #
  # These are passed through but are specific to the Ollama/llama.cpp backend:
  #
  # - `num_ctx` - Context window size (default: 2048)
  # - `num_predict` - Max tokens to generate (default: 128, -1 = infinite)
  # - `stop` - Stop sequences to end generation
  #
  # ## Example
  #
  # ```
  # # For classification (deterministic)
  # opts = Slim::Options.new(temperature: 0.1, top_k: 1)
  #
  # # For creative generation
  # opts = Slim::Options.new(temperature: 0.8, top_p: 0.9)
  #
  # response = client.generate("llama3.2:3b", prompt, options: opts)
  # ```
  struct Options
    # --- Standard LLM Parameters ---

    # Randomness of output. 0.0 = deterministic, 1.0 = creative, 2.0 = chaotic.
    # For classification tasks, use 0.0-0.3. Default: 0.8
    property temperature : Float64?

    # Nucleus sampling threshold. Only consider tokens whose cumulative
    # probability mass reaches this value. Range: 0.0-1.0. Default: 0.9
    property top_p : Float64?

    # Only consider the k most likely next tokens. Default: 40
    property top_k : Int32?

    # Penalize tokens that have appeared. Higher = less repetition.
    # Range: 0.0-2.0. Default: 1.1
    property repeat_penalty : Float64?

    # Random seed for reproducible generation. Same seed = same output.
    property seed : Int32?

    # --- Ollama-Specific Parameters ---

    # Context window size in tokens. Default: 2048
    property num_ctx : Int32?

    # Maximum tokens to generate. -1 for unlimited. Default: 128
    property num_predict : Int32?

    # Stop sequences - generation stops when these are encountered.
    property stop : Array(String)?

    def initialize(
      @temperature : Float64? = nil,
      @top_p : Float64? = nil,
      @top_k : Int32? = nil,
      @repeat_penalty : Float64? = nil,
      @seed : Int32? = nil,
      @num_ctx : Int32? = nil,
      @num_predict : Int32? = nil,
      @stop : Array(String)? = nil
    )
    end

    # Preset for classification tasks (deterministic).
    def self.classification : Options
      Options.new(temperature: 0.1, top_k: 1)
    end

    # Preset for creative generation.
    def self.creative : Options
      Options.new(temperature: 0.8, top_p: 0.9)
    end

    # Convert to hash for JSON serialization.
    def to_h : Hash(String, Float64 | Int32 | Array(String))
      h = {} of String => Float64 | Int32 | Array(String)
      h["temperature"] = temperature.not_nil! if temperature
      h["top_p"] = top_p.not_nil! if top_p
      h["top_k"] = top_k.not_nil! if top_k
      h["repeat_penalty"] = repeat_penalty.not_nil! if repeat_penalty
      h["seed"] = seed.not_nil! if seed
      h["num_ctx"] = num_ctx.not_nil! if num_ctx
      h["num_predict"] = num_predict.not_nil! if num_predict
      h["stop"] = stop.not_nil! if stop
      h
    end
  end
end
