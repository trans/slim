require "json"

module Slim
  # A chat message with role and content.
  #
  # Roles are typically "system", "user", or "assistant".
  struct Message
    include JSON::Serializable

    property role : String
    property content : String

    def initialize(@role : String, @content : String)
    end
  end
end
