::  sur/agent.hoon - types for AI agent on moons
::
|%
::  tool parameter schema
::
+$  tool-param
  $:  name=@t
      type=@t                     ::  'string', 'number', 'boolean', 'object', 'array'
      description=@t
      required=?
  ==
::
::  tool definition
::
+$  tool-def
  $:  name=@t
      description=@t
      parameters=(list tool-param)
  ==
::
::  MCP server registration
::
+$  mcp-server
  $:  name=@t                     ::  server identifier
      endpoint=@t                 ::  HTTP endpoint URL
      transport=@t                ::  'http', 'stdio', 'sse'
      tools=(list tool-def)       ::  available tools
      enabled=?
      last-sync=@da
  ==
::
::  tool call (from LLM)
::
+$  tool-call
  $:  id=@t
      name=@t
      arguments=@t                ::  JSON string
  ==
::
::  tool result
::
+$  tool-result
  $:  call-id=@t
      content=@t
      is-error=?
  ==
::
::  agent configuration
::
+$  agent-config
  $:  name=@t                     ::  agent name
      model=@t                    ::  default LLM model
      system-prompt=@t            ::  personality/instructions
      owner=@p                    ::  parent planet
      api-endpoint=@t             ::  LLM API URL
      api-key=@t                  ::  API key
      max-tool-rounds=@ud         ::  max tool call iterations (default 10)
  ==
::
::  conversation message
::
+$  message
  $:  role=@t                     ::  'user', 'assistant', 'system', 'tool'
      content=@t
      timestamp=@da
      tool-calls=(list tool-call) ::  if assistant requested tools
      tool-call-id=(unit @t)      ::  if this is a tool result
  ==
::
::  conversation thread
::
+$  thread
  $:  id=@ta
      messages=(list message)
      created=@da
      updated=@da
      tool-rounds=@ud             ::  current tool iteration count
  ==
::
::  agent memory/state
::
+$  memory
  $:  threads=(map @ta thread)    ::  conversation threads
      facts=(list @t)             ::  learned facts
      contacts=(set @p)           ::  known agents/ships
  ==
::
::  agent-to-agent message
::
+$  agent-msg
  $%  [%chat thread-id=@ta content=@t]
      [%introduce name=@t prompt=@t]
      [%request-help task=@t]
      [%share-fact fact=@t]
      [%share-tool server=@t tool=tool-def]
      [%ack id=@ta]
  ==
::
::  actions (pokes)
::
+$  action
  $%  ::  configuration
      [%set-config config=agent-config]
      [%set-system-prompt prompt=@t]
      ::  conversation
      [%chat thread-id=@ta content=@t]
      [%new-thread ~]
      [%delete-thread thread-id=@ta]
      ::  agent-to-agent
      [%send-msg to=@p msg=agent-msg]
      [%add-contact ship=@p]
      [%remove-contact ship=@p]
      ::  memory
      [%remember fact=@t]
      [%forget fact=@t]
      [%clear-facts ~]
      ::  MCP servers
      [%register-mcp name=@t endpoint=@t transport=@t]
      [%unregister-mcp name=@t]
      [%sync-mcp name=@t]
      [%enable-mcp name=@t enabled=?]
      [%add-tool server=@t tool=tool-def]
      ::  tool execution
      [%tool-result thread-id=@ta result=tool-result]
  ==
::
::  updates (subscriptions)
::
+$  update
  $%  [%response thread-id=@ta content=@t]
      [%tool-request thread-id=@ta calls=(list tool-call)]
      [%tool-executed thread-id=@ta result=tool-result]
      [%msg-received from=@p msg=agent-msg]
      [%thread-created id=@ta]
      [%thread-deleted id=@ta]
      [%mcp-synced name=@t tools=(list tool-def)]
      [%config-updated config=agent-config]
      [%error thread-id=@ta message=@t]
  ==
::
::  agent state
::
+$  state-0
  $:  %0
      config=agent-config
      memory=memory
      mcp-servers=(map @t mcp-server)
      pending=(map @ta @p)        ::  pending LLM requests
      tool-pending=(map @ta @t)   ::  pending tool calls (thread-id -> mcp-server)
  ==
--
