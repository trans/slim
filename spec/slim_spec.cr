require "./spec_helper"

Spectator.describe Slim do
  describe "VERSION" do
    it "has a version" do
      expect(Slim::VERSION).to eq("0.1.0")
    end
  end

  describe Slim::Message do
    it "creates a message with role and content" do
      msg = Slim::Message.new("user", "Hello")
      expect(msg.role).to eq("user")
      expect(msg.content).to eq("Hello")
    end

    it "serializes to JSON" do
      msg = Slim::Message.new("system", "You are helpful.")
      json = msg.to_json
      expect(json).to contain(%("role":"system"))
      expect(json).to contain(%("content":"You are helpful."))
    end
  end

  describe Slim::Response do
    it "parses generate response" do
      json = %({
        "model": "llama3.2:3b",
        "response": "Hello!",
        "done": true,
        "eval_count": 10,
        "eval_duration": 1000000000
      })

      response = Slim::Response.from_json(json)
      expect(response.text).to eq("Hello!")
      expect(response.done).to be_true
      expect(response.content).to eq("Hello!")
    end

    it "parses chat response" do
      json = %({
        "model": "llama3.2:3b",
        "message": {"role": "assistant", "content": "Hi there!"},
        "done": true
      })

      response = Slim::Response.from_json(json)
      expect(response.message).not_to be_nil
      expect(response.content).to eq("Hi there!")
    end

    it "calculates tokens per second" do
      json = %({
        "done": true,
        "eval_count": 100,
        "eval_duration": 2000000000
      })

      response = Slim::Response.from_json(json)
      expect(response.tokens_per_second).to eq(50.0)
    end
  end

  describe Slim::Client do
    it "uses default host" do
      client = Slim::Client.new
      expect(client.host).to eq("http://localhost:11434")
    end

    it "accepts custom host" do
      client = Slim::Client.new("http://myhost:8080")
      expect(client.host).to eq("http://myhost:8080")
    end
  end
end

# Integration tests (require running Ollama)
Spectator.describe Slim::Client, tags: [:integration] do
  let(client) { Slim::Client.new }

  describe "#ping" do
    it "checks if Ollama is reachable" do
      # This will fail if Ollama isn't running
      expect(client.ping).to be_true
    end
  end

  describe "#list_models" do
    it "lists available models" do
      models = client.list_models
      expect(models).to be_a(Array(Slim::ModelInfo))
    end
  end

  describe "#generate" do
    it "generates a completion" do
      response = client.generate("llama3.2:3b", "Say hello in one word.")
      expect(response.done).to be_true
      expect(response.content).not_to be_empty
    end
  end
end
