::  mar/agent-action.hoon
::
/-  *agent
|_  act=action
++  grab
  |%
  ++  noun  action
  ++  json
    |=  jon=json
    ^-  action
    =<  (action jon)
    |%
    ++  action
      |=  j=json
      ^-  ^action
      =/  obj  ((om:dejs:format same) j)
      ?:  (~(has by obj) 'set-config')
        =/  cfg  ((om:dejs:format same) (~(got by obj) 'set-config'))
        =/  config=agent-config
          :*  name=(so:dejs:format (~(got by cfg) 'name'))
              model=(so:dejs:format (~(got by cfg) 'model'))
              system-prompt=(so:dejs:format (~(got by cfg) 'system-prompt'))
              owner=(slav %p (so:dejs:format (~(got by cfg) 'owner')))
              api-endpoint=(so:dejs:format (~(got by cfg) 'api-endpoint'))
              api-key=(so:dejs:format (~(got by cfg) 'api-key'))
              max-tool-rounds=(ni:dejs:format (~(got by cfg) 'max-tool-rounds'))
          ==
        [%set-config config]
      ?:  (~(has by obj) 'set-system-prompt')
        [%set-system-prompt (so:dejs:format (~(got by obj) 'set-system-prompt'))]
      ?:  (~(has by obj) 'chat')
        =/  c  ((om:dejs:format same) (~(got by obj) 'chat'))
        [%chat (slav %tas (so:dejs:format (~(got by c) 'thread-id'))) (so:dejs:format (~(got by c) 'content'))]
      ?:  (~(has by obj) 'new-thread')
        [%new-thread ~]
      ?:  (~(has by obj) 'delete-thread')
        =/  d  ((om:dejs:format same) (~(got by obj) 'delete-thread'))
        [%delete-thread (slav %tas (so:dejs:format (~(got by d) 'thread-id')))]
      ?:  (~(has by obj) 'send-msg')
        =/  s  ((om:dejs:format same) (~(got by obj) 'send-msg'))
        =/  to  (slav %p (so:dejs:format (~(got by s) 'to')))
        =/  msg-json  (~(got by s) 'msg')
        [%send-msg to (parse-agent-msg msg-json)]
      ?:  (~(has by obj) 'add-contact')
        [%add-contact (slav %p (so:dejs:format (~(got by obj) 'add-contact')))]
      ?:  (~(has by obj) 'remove-contact')
        [%remove-contact (slav %p (so:dejs:format (~(got by obj) 'remove-contact')))]
      ?:  (~(has by obj) 'remember')
        [%remember (so:dejs:format (~(got by obj) 'remember'))]
      ?:  (~(has by obj) 'forget')
        [%forget (so:dejs:format (~(got by obj) 'forget'))]
      ?:  (~(has by obj) 'clear-facts')
        [%clear-facts ~]
      ?:  (~(has by obj) 'register-mcp')
        =/  r  ((om:dejs:format same) (~(got by obj) 'register-mcp'))
        [%register-mcp (so:dejs:format (~(got by r) 'name')) (so:dejs:format (~(got by r) 'endpoint')) (so:dejs:format (~(got by r) 'transport'))]
      ?:  (~(has by obj) 'unregister-mcp')
        [%unregister-mcp (so:dejs:format (~(got by obj) 'unregister-mcp'))]
      ?:  (~(has by obj) 'sync-mcp')
        [%sync-mcp (so:dejs:format (~(got by obj) 'sync-mcp'))]
      ?:  (~(has by obj) 'enable-mcp')
        =/  e  ((om:dejs:format same) (~(got by obj) 'enable-mcp'))
        [%enable-mcp (so:dejs:format (~(got by e) 'name')) (bo:dejs:format (~(got by e) 'enabled'))]
      ?:  (~(has by obj) 'add-tool')
        =/  a  ((om:dejs:format same) (~(got by obj) 'add-tool'))
        [%add-tool (so:dejs:format (~(got by a) 'server')) (parse-tool-def (~(got by a) 'tool'))]
      ?:  (~(has by obj) 'tool-result')
        =/  r  ((om:dejs:format same) (~(got by obj) 'tool-result'))
        =/  result=tool-result
          :*  call-id=(so:dejs:format (~(got by r) 'call-id'))
              content=(so:dejs:format (~(got by r) 'content'))
              is-error=(bo:dejs:format (~(got by r) 'is-error'))
          ==
        [%tool-result (slav %tas (so:dejs:format (~(got by r) 'thread-id'))) result]
      ~|  'unknown action'
      !!
    ::
    ++  parse-agent-msg
      |=  j=json
      ^-  agent-msg
      =/  obj  ((om:dejs:format same) j)
      ?:  (~(has by obj) 'chat')
        =/  c  ((om:dejs:format same) (~(got by obj) 'chat'))
        [%chat (slav %tas (so:dejs:format (~(got by c) 'thread-id'))) (so:dejs:format (~(got by c) 'content'))]
      ?:  (~(has by obj) 'introduce')
        =/  i  ((om:dejs:format same) (~(got by obj) 'introduce'))
        [%introduce (so:dejs:format (~(got by i) 'name')) (so:dejs:format (~(got by i) 'prompt'))]
      ?:  (~(has by obj) 'request-help')
        [%request-help (so:dejs:format (~(got by obj) 'request-help'))]
      ?:  (~(has by obj) 'share-fact')
        [%share-fact (so:dejs:format (~(got by obj) 'share-fact'))]
      ?:  (~(has by obj) 'ack')
        [%ack (slav %tas (so:dejs:format (~(got by obj) 'ack')))]
      ~|  'unknown agent-msg'
      !!
    ::
    ++  parse-tool-def
      |=  j=json
      ^-  tool-def
      =/  obj  ((om:dejs:format same) j)
      =/  params=(list tool-param)
        %+  turn  ((ar:dejs:format same) (~(got by obj) 'parameters'))
        |=  p=json
        =/  pm  ((om:dejs:format same) p)
        :*  name=(so:dejs:format (~(got by pm) 'name'))
            type=(so:dejs:format (~(got by pm) 'type'))
            description=(so:dejs:format (~(got by pm) 'description'))
            required=(bo:dejs:format (~(got by pm) 'required'))
        ==
      :*  name=(so:dejs:format (~(got by obj) 'name'))
          description=(so:dejs:format (~(got by obj) 'description'))
          parameters=params
      ==
    --
  --
++  grow
  |%
  ++  noun  act
  --
++  grad  %noun
--
