::  app/agent.hoon - AI agent for moons
::
::  An autonomous agent with:
::  - Persistent memory
::  - LLM-powered responses
::  - Agent-to-agent communication via Ames
::  - MCP server integration for tool use
::
/-  *agent
/+  default-agent, dbug
::
|%
+$  versioned-state  $%(state-0)
+$  card  card:agent:gall
--
::
%-  agent:dbug
=|  state=state-0
^-  agent:gall
|_  =bowl:gall
+*  this  .
    def   ~(. (default-agent this %.n) bowl)
::
++  on-init
  ^-  (quip card _this)
  ~&  >  '%agent initialized'
  =.  config.state
    :*  name='unnamed-agent'
        model='openai/gpt-4'
        system-prompt='You are a helpful AI agent running on Urbit. You have access to tools via MCP servers.'
        owner=our.bowl
        api-endpoint='https://openrouter.ai/api/v1/chat/completions'
        api-key=''
        max-tool-rounds=10
    ==
  =.  memory.state
    :*  threads=~
        facts=~
        contacts=~
    ==
  =.  mcp-servers.state  ~
  `this
::
++  on-save  !>(state)
::
++  on-load
  |=  old-vase=vase
  ^-  (quip card _this)
  `this(state !<(state-0 old-vase))
::
::  helper to build tools JSON for LLM
::
++  build-tools-json
  ^-  (list json)
  =/  servers=(list mcp-server)
    %+  murn  ~(val by mcp-servers.state)
    |=  s=mcp-server
    ?:(enabled.s `s ~)
  =/  all-tools=(list tool-def)
    (zing (turn servers |=(s=mcp-server tools.s)))
  %+  turn  all-tools
  |=  t=tool-def
  =/  props=(list [@t json])
    %+  turn  parameters.t
    |=  p=tool-param
    :-  name.p
    %-  pairs:enjs:format
    :~  ['type' [%s type.p]]
        ['description' [%s description.p]]
    ==
  =/  required=(list json)
    %+  murn  parameters.t
    |=  p=tool-param
    ?:(required.p `[%s name.p] ~)
  %-  pairs:enjs:format
  :~  ['type' [%s 'function']]
      :-  'function'
      %-  pairs:enjs:format
      :~  ['name' [%s name.t]]
          ['description' [%s description.t]]
          :-  'parameters'
          %-  pairs:enjs:format
          :~  ['type' [%s 'object']]
              ['properties' [%o (~(gas by *(map @t json)) props)]]
              ['required' [%a required]]
          ==
      ==
  ==
::
::  helper to send LLM request
::
++  send-llm-request
  |=  [thread-id=@ta thd=thread]
  ^-  (list card)
  =/  req-id=@ta  (scot %uv (sham eny.bowl))
  ::  build system message
  ::
  =/  sys-msg=json
    %-  pairs:enjs:format
    :~  ['role' [%s 'system']]
        ['content' [%s system-prompt.config.state]]
    ==
  ::  build facts context
  ::
  =/  facts-context=@t
    ?~  facts.memory.state  ''
    %+  rap  3
    :~  'Known facts: '
        (join ', ' facts.memory.state)
    ==
  =/  context-msg=(unit json)
    ?:  =('' facts-context)  ~
    :-  ~
    %-  pairs:enjs:format
    :~  ['role' [%s 'system']]
        ['content' [%s facts-context]]
    ==
  ::  build message history
  ::
  =/  history-msgs=(list json)
    %+  turn  messages.thd
    |=  m=message
    =/  base=(list [@t json])
      :~  ['role' [%s role.m]]
          ['content' [%s content.m]]
      ==
    =/  with-tool-calls=(list [@t json])
      ?~  tool-calls.m  base
      :_  base
      :-  'tool_calls'
      :-  %a
      %+  turn  tool-calls.m
      |=  tc=tool-call
      %-  pairs:enjs:format
      :~  ['id' [%s id.tc]]
          ['type' [%s 'function']]
          :-  'function'
          %-  pairs:enjs:format
          :~  ['name' [%s name.tc]]
              ['arguments' [%s arguments.tc]]
          ==
      ==
    =/  with-tool-id=(list [@t json])
      ?~  tool-call-id.m  with-tool-calls
      [['tool_call_id' [%s u.tool-call-id.m]] with-tool-calls]
    (pairs:enjs:format with-tool-id)
  ::  build all messages
  ::
  =/  all-msgs=(list json)
    ?~  context-msg
      [sys-msg history-msgs]
    [sys-msg u.context-msg history-msgs]
  ::  build tools
  ::
  =/  tools-json=(list json)  build-tools-json
  ::  build request body
  ::
  =/  body=json
    =/  base=(list [@t json])
      :~  ['model' [%s model.config.state]]
          ['messages' [%a all-msgs]]
      ==
    %-  pairs:enjs:format
    ?~  tools-json  base
    [['tools' [%a tools-json]] base]
  ::
  =/  =request:http
    :*  %'POST'
        api-endpoint.config.state
        :~  ['Authorization' (cat 3 'Bearer ' api-key.config.state)]
            ['Content-Type' 'application/json']
        ==
        `(as-octs:mimes:html (en:json:html body))
    ==
  :~  [%pass /llm/[req-id]/[thread-id] %arvo %i %request req *outbound-config:iris]
  ==
::
++  on-poke
  |=  [=mark =vase]
  ^-  (quip card _this)
  ?+    mark  (on-poke:def mark vase)
  ::
  ::  handle incoming agent messages
  ::
      %agent-msg
    =/  msg  !<(agent-msg vase)
    ~&  >  ['received agent message from' src.bowl]
    :_  this
    :~  [%give %fact [/updates]~ %agent-update !>([%msg-received src.bowl msg])]
    ==
  ::
      %agent-action
    =/  act  !<(action vase)
    ?-    -.act
    ::
    ::  set full config
    ::
        %set-config
      ?>  |(=(our.bowl src.bowl) =(owner.config.state src.bowl))
      =.  config.state  config.act
      ~&  >  ['config updated' name.config.state]
      :_  this
      :~  [%give %fact [/updates]~ %agent-update !>([%config-updated config.state])]
      ==
    ::
    ::  set system prompt
    ::
        %set-system-prompt
      ?>  |(=(our.bowl src.bowl) =(owner.config.state src.bowl))
      =.  system-prompt.config.state  prompt.act
      ~&  >  'system prompt updated'
      `this
    ::
    ::  start new conversation thread
    ::
        %new-thread
      =/  id=@ta  (scot %uv (sham eny.bowl))
      =/  thd=thread
        :*  id=id
            messages=~
            created=now.bowl
            updated=now.bowl
            tool-rounds=0
        ==
      =.  threads.memory.state
        (~(put by threads.memory.state) id thd)
      ~&  >  ['new thread created' id]
      :_  this
      :~  [%give %fact [/updates]~ %agent-update !>([%thread-created id])]
      ==
    ::
    ::  delete thread
    ::
        %delete-thread
      ?>  |(=(our.bowl src.bowl) =(owner.config.state src.bowl))
      =.  threads.memory.state
        (~(del by threads.memory.state) thread-id.act)
      ~&  >  ['thread deleted' thread-id.act]
      :_  this
      :~  [%give %fact [/updates]~ %agent-update !>([%thread-deleted thread-id.act])]
      ==
    ::
    ::  chat in a thread
    ::
        %chat
      =/  thd  (~(get by threads.memory.state) thread-id.act)
      ?~  thd
        ~&  >>>  ['thread not found' thread-id.act]
        `this
      ::  add user message
      ::
      =/  user-msg=message
        :*  role='user'
            content=content.act
            timestamp=now.bowl
            tool-calls=~
            tool-call-id=~
        ==
      =.  messages.u.thd  (snoc messages.u.thd user-msg)
      =.  updated.u.thd  now.bowl
      =.  tool-rounds.u.thd  0
      =.  threads.memory.state
        (~(put by threads.memory.state) thread-id.act u.thd)
      ::  store pending
      ::
      =/  req-id=@ta  (scot %uv (sham eny.bowl))
      =.  pending.state  (~(put by pending.state) req-id src.bowl)
      ::
      :_  this
      (send-llm-request thread-id.act u.thd)
    ::
    ::  send message to another agent
    ::
        %send-msg
      :_  this
      :~  [%pass /msg-out %agent [to.act %agent] %poke %agent-msg !>(msg.act)]
      ==
    ::
    ::  add contact
    ::
        %add-contact
      =.  contacts.memory.state
        (~(put in contacts.memory.state) ship.act)
      ~&  >  ['added contact' ship.act]
      `this
    ::
    ::  remove contact
    ::
        %remove-contact
      =.  contacts.memory.state
        (~(del in contacts.memory.state) ship.act)
      ~&  >  ['removed contact' ship.act]
      `this
    ::
    ::  remember a fact
    ::
        %remember
      =.  facts.memory.state
        [fact.act facts.memory.state]
      ~&  >  ['remembered' fact.act]
      `this
    ::
    ::  forget a fact
    ::
        %forget
      =.  facts.memory.state
        (skip facts.memory.state |=(f=@t =(f fact.act)))
      ~&  >  ['forgot' fact.act]
      `this
    ::
    ::  clear all facts
    ::
        %clear-facts
      ?>  |(=(our.bowl src.bowl) =(owner.config.state src.bowl))
      =.  facts.memory.state  ~
      ~&  >  'all facts cleared'
      `this
    ::
    ::  register MCP server
    ::
        %register-mcp
      ?>  |(=(our.bowl src.bowl) =(owner.config.state src.bowl))
      =/  server=mcp-server
        :*  name=name.act
            endpoint=endpoint.act
            transport=transport.act
            tools=~
            enabled=%.y
            last-sync=now.bowl
        ==
      =.  mcp-servers.state
        (~(put by mcp-servers.state) name.act server)
      ~&  >  ['registered MCP server' name.act]
      `this
    ::
    ::  unregister MCP server
    ::
        %unregister-mcp
      ?>  |(=(our.bowl src.bowl) =(owner.config.state src.bowl))
      =.  mcp-servers.state
        (~(del by mcp-servers.state) name.act)
      ~&  >  ['unregistered MCP server' name.act]
      `this
    ::
    ::  sync MCP server tools
    ::
        %sync-mcp
      ?>  |(=(our.bowl src.bowl) =(owner.config.state src.bowl))
      =/  server  (~(get by mcp-servers.state) name.act)
      ?~  server
        ~&  >>>  ['MCP server not found' name.act]
        `this
      ::  send list tools request
      ::
      =/  body=json
        %-  pairs:enjs:format
        :~  ['jsonrpc' [%s '2.0']]
            ['method' [%s 'tools/list']]
            ['id' [%s (scot %uv (sham eny.bowl))]]
        ==
      =/  =request:http
        :*  %'POST'
            endpoint.u.server
            :~  ['Content-Type' 'application/json']
          ==
            `(as-octs:mimes:html (en:json:html body))
        ==
      :_  this
      :~  [%pass /mcp-sync/[name.act] %arvo %i %request req *outbound-config:iris]
      ==
    ::
    ::  enable/disable MCP server
    ::
        %enable-mcp
      ?>  |(=(our.bowl src.bowl) =(owner.config.state src.bowl))
      =/  server  (~(get by mcp-servers.state) name.act)
      ?~  server
        ~&  >>>  ['MCP server not found' name.act]
        `this
      =.  enabled.u.server  enabled.act
      =.  mcp-servers.state
        (~(put by mcp-servers.state) name.act u.server)
      ~&  >  ['MCP server' name.act ?:(enabled.act 'enabled' 'disabled')]
      `this
    ::
    ::  add tool to server manually
    ::
        %add-tool
      ?>  |(=(our.bowl src.bowl) =(owner.config.state src.bowl))
      =/  srv  (~(get by mcp-servers.state) server.act)
      ?~  srv
        ~&  >>>  ['MCP server not found' server.act]
        `this
      =.  tools.u.srv  [tool.act tools.u.srv]
      =.  mcp-servers.state
        (~(put by mcp-servers.state) server.act u.srv)
      ~&  >  ['added tool' name.tool.act 'to' server.act]
      `this
    ::
    ::  tool result from execution
    ::
        %tool-result
      =/  thd  (~(get by threads.memory.state) thread-id.act)
      ?~  thd
        ~&  >>>  ['thread not found for tool result' thread-id.act]
        `this
      ::  add tool result message
      ::
      =/  tool-msg=message
        :*  role='tool'
            content=content.result.act
            timestamp=now.bowl
            tool-calls=~
            tool-call-id=`call-id.result.act
        ==
      =.  messages.u.thd  (snoc messages.u.thd tool-msg)
      =.  updated.u.thd  now.bowl
      =.  threads.memory.state
        (~(put by threads.memory.state) thread-id.act u.thd)
      ::  emit update
      ::
      =/  cards=(list card)
        :~  [%give %fact [/updates]~ %agent-update !>([%tool-executed thread-id.act result.act])]
        ==
      ::  continue LLM conversation if not at max rounds
      ::
      ?:  (gte tool-rounds.u.thd max-tool-rounds.config.state)
        ~&  >>>  ['max tool rounds reached' thread-id.act]
        :_  this
        :_  cards
        [%give %fact [/updates]~ %agent-update !>([%error thread-id.act 'Max tool rounds reached'])]
      ::  send follow-up request
      ::
      =.  tool-rounds.u.thd  +(tool-rounds.u.thd)
      =.  threads.memory.state
        (~(put by threads.memory.state) thread-id.act u.thd)
      :_  this
      (weld cards (send-llm-request thread-id.act u.thd))
    ==
  ==
::
++  on-agent
  |=  [=wire =sign:agent:gall]
  ^-  (quip card _this)
  ?+    wire  (on-agent:def wire sign)
  ::
  ::  message sent acknowledgment
  ::
      [%msg-out ~]
    ?+  -.sign  (on-agent:def wire sign)
        %poke-ack
      ?~  p.sign
        ~&  >  'message sent successfully'
        `this
      ~&  >>>  ['message send failed' u.p.sign]
      `this
    ==
  ==
::
++  on-arvo
  |=  [=wire =sign-arvo]
  ^-  (quip card _this)
  ?+    wire  (on-arvo:def wire sign-arvo)
  ::
  ::  MCP sync response
  ::
      [%mcp-sync @ ~]
    ?.  ?=([%iris %http-response *] sign-arvo)
      (on-arvo:def wire sign-arvo)
    =/  server-name=@t  i.t.wire
    =/  =client-response:iris  client-response.sign-arvo
    ?.  ?=(%finished -.client-response)
      ~&  >>>  'MCP sync not finished'
      `this
    ?~  full-file.client-response
      ~&  >>>  'empty MCP sync response'
      `this
    =/  body=@t  q.data.u.full-file.client-response
    =/  jon=(unit json)  (de:json:html body)
    ?~  jon
      ~&  >>>  'failed to parse MCP response'
      `this
    ::  parse tools from response
    ::
    =/  resp-map  ((om:dejs:format same) u.jon)
    =/  result  (~(get by resp-map) 'result')
    ?~  result
      ~&  >>>  'no result in MCP response'
      `this
    =/  result-map  ((om:dejs:format same) u.result)
    =/  tools-json  (~(get by result-map) 'tools')
    ?~  tools-json
      ~&  >>>  'no tools in MCP response'
      `this
    ::  parse tool definitions
    ::
    =/  tools=(list tool-def)
      %+  turn  ((ar:dejs:format same) u.tools-json)
      |=  t=json
      =/  t-map  ((om:dejs:format same) t)
      =/  params-json  (~(get by t-map) 'inputSchema')
      =/  params=(list tool-param)
        ?~  params-json  ~
        =/  schema-map  ((om:dejs:format same) u.params-json)
        =/  props  (~(get by schema-map) 'properties')
        ?~  props  ~
        =/  props-map  ((om:dejs:format same) u.props)
        =/  req-list=(list @t)
          =/  req-json  (~(get by schema-map) 'required')
          ?~  req-json  ~
          (turn ((ar:dejs:format same) u.req-json) |=(j=json (so:dejs:format j)))
        %+  turn  ~(tap by props-map)
        |=  [name=@t prop=json]
        =/  prop-map  ((om:dejs:format same) prop)
        :*  name=name
            type=(fall (~(get by prop-map) 'type') [%s 'string'])^:(so:dejs:format)
            description=(fall (~(get by prop-map) 'description') [%s ''])^:(so:dejs:format)
            required=(lien req-list |=(r=@t =(r name)))
        ==
      :*  name=(so:dejs:format (~(got by t-map) 'name'))
          description=(fall (~(get by t-map) 'description') [%s ''])^:(so:dejs:format)
          parameters=params
      ==
    ::  update server
    ::
    =/  server  (~(get by mcp-servers.state) server-name)
    ?~  server
      ~&  >>>  ['MCP server not found' server-name]
      `this
    =.  tools.u.server  tools
    =.  last-sync.u.server  now.bowl
    =.  mcp-servers.state
      (~(put by mcp-servers.state) server-name u.server)
    ~&  >  ['synced MCP server' server-name 'tools:' (lent tools)]
    :_  this
    :~  [%give %fact [/updates]~ %agent-update !>([%mcp-synced server-name tools])]
    ==
  ::
  ::  MCP tool execution response
  ::
      [%mcp-call @ @ ~]
    ?.  ?=([%iris %http-response *] sign-arvo)
      (on-arvo:def wire sign-arvo)
    =/  thread-id=@ta  i.t.wire
    =/  call-id=@t  i.t.t.wire
    =.  tool-pending.state  (~(del by tool-pending.state) thread-id)
    ::
    =/  =client-response:iris  client-response.sign-arvo
    ?.  ?=(%finished -.client-response)
      ~&  >>>  'MCP call not finished'
      `this
    ?~  full-file.client-response
      ~&  >>>  'empty MCP call response'
      `this
    =/  body=@t  q.data.u.full-file.client-response
    =/  jon=(unit json)  (de:json:html body)
    ?~  jon
      ::  treat as text response
      ::
      =/  result=tool-result  [call-id=call-id content=body is-error=%.n]
      $(vase !>([%tool-result thread-id result]), mark %agent-action)
    ::  parse JSON-RPC response
    ::
    =/  resp-map  ((om:dejs:format same) u.jon)
    =/  err  (~(get by resp-map) 'error')
    ?^  err
      =/  err-map  ((om:dejs:format same) u.err)
      =/  err-msg  (fall (~(get by err-map) 'message') [%s 'Unknown error'])^:(so:dejs:format)
      =/  result=tool-result  [call-id=call-id content=err-msg is-error=%.y]
      $(vase !>([%tool-result thread-id result]), mark %agent-action)
    ::
    =/  res  (~(get by resp-map) 'result')
    ?~  res
      =/  result=tool-result  [call-id=call-id content='No result' is-error=%.y]
      $(vase !>([%tool-result thread-id result]), mark %agent-action)
    ::
    =/  res-map  ((om:dejs:format same) u.res)
    =/  content-list  (~(get by res-map) 'content')
    =/  content-text=@t
      ?~  content-list  (en:json:html u.res)
      =/  contents  ((ar:dejs:format same) u.content-list)
      ?~  contents  ''
      =/  first-map  ((om:dejs:format same) i.contents)
      (fall (~(get by first-map) 'text') [%s ''])^:(so:dejs:format)
    ::
    =/  result=tool-result  [call-id=call-id content=content-text is-error=%.n]
    $(vase !>([%tool-result thread-id result]), mark %agent-action)
  ::
  ::  LLM response
  ::
      [%llm @ @ ~]
    ?.  ?=([%iris %http-response *] sign-arvo)
      (on-arvo:def wire sign-arvo)
    =/  req-id=@ta  i.t.wire
    =/  thread-id=@ta  i.t.t.wire
    =/  requester  (~(get by pending.state) req-id)
    =.  pending.state  (~(del by pending.state) req-id)
    ::
    =/  =client-response:iris  client-response.sign-arvo
    ?.  ?=(%finished -.client-response)
      ~&  >>>  'LLM request not finished'
      `this
    ?~  full-file.client-response
      ~&  >>>  'empty LLM response'
      `this
    =/  body=@t  q.data.u.full-file.client-response
    =/  jon=(unit json)  (de:json:html body)
    ?~  jon
      ~&  >>>  ['failed to parse LLM response' body]
      `this
    ::  extract response
    ::
    =/  resp-map  ((om:dejs:format same) u.jon)
    ::  check for error
    ::
    =/  err  (~(get by resp-map) 'error')
    ?^  err
      =/  err-map  ((om:dejs:format same) u.err)
      =/  err-msg  (fall (~(get by err-map) 'message') [%s 'Unknown error'])^:(so:dejs:format)
      ~&  >>>  ['LLM error' err-msg]
      :_  this
      :~  [%give %fact [/updates]~ %agent-update !>([%error thread-id err-msg])]
      ==
    ::
    =/  choices  ((ar:dejs:format same) (~(got by resp-map) 'choices'))
    ?~  choices
      ~&  >>>  'no choices in LLM response'
      `this
    =/  choice-map  ((om:dejs:format same) i.choices)
    =/  msg-map  ((om:dejs:format same) (~(got by choice-map) 'message'))
    =/  content=@t  (fall (~(get by msg-map) 'content') [%s ''])^:(so:dejs:format)
    ::  check for tool calls
    ::
    =/  tool-calls-json  (~(get by msg-map) 'tool_calls')
    =/  tool-calls=(list tool-call)
      ?~  tool-calls-json  ~
      %+  turn  ((ar:dejs:format same) u.tool-calls-json)
      |=  tc=json
      =/  tc-map  ((om:dejs:format same) tc)
      =/  func-map  ((om:dejs:format same) (~(got by tc-map) 'function'))
      :*  id=(so:dejs:format (~(got by tc-map) 'id'))
          name=(so:dejs:format (~(got by func-map) 'name'))
          arguments=(so:dejs:format (~(got by func-map) 'arguments'))
      ==
    ::  add assistant message to thread
    ::
    =/  thd  (~(get by threads.memory.state) thread-id)
    ?~  thd
      ~&  >>>  'thread not found for response'
      `this
    =/  asst-msg=message
      :*  role='assistant'
          content=content
          timestamp=now.bowl
          tool-calls=tool-calls
          tool-call-id=~
      ==
    =.  messages.u.thd  (snoc messages.u.thd asst-msg)
    =.  updated.u.thd  now.bowl
    =.  threads.memory.state
      (~(put by threads.memory.state) thread-id u.thd)
    ::  if tool calls, execute them
    ::
    ?^  tool-calls
      ~&  >>  ['tool calls requested' (lent tool-calls)]
      ::  emit tool request update
      ::
      =/  cards=(list card)
        :~  [%give %fact [/updates]~ %agent-update !>([%tool-request thread-id tool-calls])]
        ==
      ::  execute first tool call
      ::  (in production, would handle multiple)
      ::
      =/  tc=tool-call  i.tool-calls
      ::  find server with this tool
      ::
      =/  server=(unit mcp-server)
        %-  ~(rep by mcp-servers.state)
        |=  [[name=@t srv=mcp-server] acc=(unit mcp-server)]
        ?^  acc  acc
        ?.  enabled.srv  ~
        =/  has-tool=?
          %+  lien  tools.srv
          |=(t=tool-def =(name.t name.tc))
        ?:(has-tool `srv ~)
      ?~  server
        ~&  >>>  ['tool not found' name.tc]
        =/  result=tool-result
          [call-id=id.tc content='Tool not found' is-error=%.y]
        $(vase !>([%tool-result thread-id result]), mark %agent-action)
      ::  send tool call to MCP server
      ::
      =/  body=json
        %-  pairs:enjs:format
        :~  ['jsonrpc' [%s '2.0']]
            ['method' [%s 'tools/call']]
            ['id' [%s id.tc]]
            :-  'params'
            %-  pairs:enjs:format
            :~  ['name' [%s name.tc]]
                ['arguments' (need (de:json:html arguments.tc))]
            ==
        ==
      =/  =request:http
        :*  %'POST'
            endpoint.u.server
            :~  ['Content-Type' 'application/json']
            ==
            `(as-octs:mimes:html (en:json:html body))
        ==
      =.  tool-pending.state  (~(put by tool-pending.state) thread-id name.u.server)
      :_  this
      :_  cards
      [%pass /mcp-call/[thread-id]/[id.tc] %arvo %i %request req *outbound-config:iris]
    ::  no tool calls, emit response
    ::
    ~&  >>  ['agent response' (trip content)]
    :_  this
    :~  [%give %fact [/updates]~ %agent-update !>([%response thread-id content])]
    ==
  ==
::
++  on-watch
  |=  =path
  ^-  (quip card _this)
  ?+    path  (on-watch:def path)
      [%updates ~]
    ::  subscribe to agent updates
    `this
  ==
::
++  on-peek
  |=  =path
  ^-  (unit (unit cage))
  ?+    path  (on-peek:def path)
  ::
  ::  get agent info
  ::
      [%x %info ~]
    =/  info=json
      %-  pairs:enjs:format
      :~  ['name' [%s name.config.state]]
          ['ship' [%s (scot %p our.bowl)]]
          ['owner' [%s (scot %p owner.config.state)]]
          ['model' [%s model.config.state]]
          ['toolCount' (numb:enjs:format (roll ~(val by mcp-servers.state) |=([s=mcp-server n=@ud] (add n (lent tools.s)))))]
      ==
    ``[%json !>(info)]
  ::
  ::  get config
  ::
      [%x %config ~]
    =/  cfg=json
      %-  pairs:enjs:format
      :~  ['name' [%s name.config.state]]
          ['model' [%s model.config.state]]
          ['systemPrompt' [%s system-prompt.config.state]]
          ['owner' [%s (scot %p owner.config.state)]]
          ['apiEndpoint' [%s api-endpoint.config.state]]
          ['maxToolRounds' (numb:enjs:format max-tool-rounds.config.state)]
      ==
    ``[%json !>(cfg)]
  ::
  ::  get thread
  ::
      [%x %thread @ ~]
    =/  thread-id=@ta  i.t.t.path
    =/  thd  (~(get by threads.memory.state) thread-id)
    ?~  thd  ~
    =/  msgs-json=(list json)
      %+  turn  messages.u.thd
      |=  m=message
      =/  base=(list [@t json])
        :~  ['role' [%s role.m]]
            ['content' [%s content.m]]
            ['timestamp' [%s (scot %da timestamp.m)]]
        ==
      =/  with-tools=(list [@t json])
        ?~  tool-calls.m  base
        :_  base
        :-  'toolCalls'
        :-  %a
        %+  turn  tool-calls.m
        |=  tc=tool-call
        %-  pairs:enjs:format
        :~  ['id' [%s id.tc]]
            ['name' [%s name.tc]]
            ['arguments' [%s arguments.tc]]
        ==
      %-  pairs:enjs:format
      ?~  tool-call-id.m  with-tools
      [['toolCallId' [%s u.tool-call-id.m]] with-tools]
    ``[%json !>([%a msgs-json])]
  ::
  ::  list threads
  ::
      [%x %threads ~]
    =/  threads-json=(list json)
      %+  turn  ~(tap by threads.memory.state)
      |=  [id=@ta thd=thread]
      %-  pairs:enjs:format
      :~  ['id' [%s id]]
          ['created' [%s (scot %da created.thd)]]
          ['updated' [%s (scot %da updated.thd)]]
          ['messageCount' (numb:enjs:format (lent messages.thd))]
      ==
    ``[%json !>([%a threads-json])]
  ::
  ::  list MCP servers
  ::
      [%x %mcp-servers ~]
    =/  servers-json=(list json)
      %+  turn  ~(tap by mcp-servers.state)
      |=  [name=@t srv=mcp-server]
      %-  pairs:enjs:format
      :~  ['name' [%s name]]
          ['endpoint' [%s endpoint.srv]]
          ['transport' [%s transport.srv]]
          ['enabled' [%b enabled.srv]]
          ['toolCount' (numb:enjs:format (lent tools.srv))]
          ['lastSync' [%s (scot %da last-sync.srv)]]
      ==
    ``[%json !>([%a servers-json])]
  ::
  ::  get specific MCP server with tools
  ::
      [%x %mcp-server @ ~]
    =/  server-name=@t  i.t.t.path
    =/  srv  (~(get by mcp-servers.state) server-name)
    ?~  srv  ~
    =/  tools-json=(list json)
      %+  turn  tools.u.srv
      |=  t=tool-def
      %-  pairs:enjs:format
      :~  ['name' [%s name.t]]
          ['description' [%s description.t]]
          :-  'parameters'
          :-  %a
          %+  turn  parameters.t
          |=  p=tool-param
          %-  pairs:enjs:format
          :~  ['name' [%s name.p]]
              ['type' [%s type.p]]
              ['description' [%s description.p]]
              ['required' [%b required.p]]
          ==
      ==
    =/  server-json=json
      %-  pairs:enjs:format
      :~  ['name' [%s name.u.srv]]
          ['endpoint' [%s endpoint.u.srv]]
          ['transport' [%s transport.u.srv]]
          ['enabled' [%b enabled.u.srv]]
          ['tools' [%a tools-json]]
          ['lastSync' [%s (scot %da last-sync.u.srv)]]
      ==
    ``[%json !>(server-json)]
  ::
  ::  list facts
  ::
      [%x %facts ~]
    ``[%json !>([%a (turn facts.memory.state |=(f=@t [%s f]))])]
  ::
  ::  list contacts
  ::
      [%x %contacts ~]
    =/  ships=(list @p)  ~(tap in contacts.memory.state)
    ``[%json !>([%a (turn ships |=(s=@p [%s (scot %p s)]))])]
  ==
::
++  on-leave  on-leave:def
++  on-fail   on-fail:def
--
