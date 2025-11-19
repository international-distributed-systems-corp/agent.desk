::  mar/agent-update.hoon
::
/-  *agent
|_  upd=update
++  grab
  |%
  ++  noun  update
  --
++  grow
  |%
  ++  noun  upd
  ++  json
    ^-  ^json
    ?-    -.upd
        %response
      %-  pairs:enjs:format
      :~  ['response' [%s content.upd]]
          ['thread-id' [%s thread-id.upd]]
      ==
    ::
        %tool-request
      %-  pairs:enjs:format
      :~  ['tool-request' [%b %.y]]
          ['thread-id' [%s thread-id.upd]]
          :-  'calls'
          :-  %a
          %+  turn  calls.upd
          |=  tc=tool-call
          %-  pairs:enjs:format
          :~  ['id' [%s id.tc]]
              ['name' [%s name.tc]]
              ['arguments' [%s arguments.tc]]
          ==
      ==
    ::
        %tool-executed
      %-  pairs:enjs:format
      :~  ['tool-executed' [%b %.y]]
          ['thread-id' [%s thread-id.upd]]
          :-  'result'
          %-  pairs:enjs:format
          :~  ['call-id' [%s call-id.result.upd]]
              ['content' [%s content.result.upd]]
              ['is-error' [%b is-error.result.upd]]
          ==
      ==
    ::
        %msg-received
      %-  pairs:enjs:format
      :~  ['msg-received' [%b %.y]]
          ['from' [%s (scot %p from.upd)]]
          :-  'msg'
          ?-    -.msg.upd
              %chat
            %-  pairs:enjs:format
            :~  ['type' [%s 'chat']]
                ['thread-id' [%s thread-id.msg.upd]]
                ['content' [%s content.msg.upd]]
            ==
              %introduce
            %-  pairs:enjs:format
            :~  ['type' [%s 'introduce']]
                ['name' [%s name.msg.upd]]
                ['prompt' [%s prompt.msg.upd]]
            ==
              %request-help
            %-  pairs:enjs:format
            :~  ['type' [%s 'request-help']]
                ['task' [%s task.msg.upd]]
            ==
              %share-fact
            %-  pairs:enjs:format
            :~  ['type' [%s 'share-fact']]
                ['fact' [%s fact.msg.upd]]
            ==
              %share-tool
            %-  pairs:enjs:format
            :~  ['type' [%s 'share-tool']]
                ['server' [%s server.msg.upd]]
            ==
              %ack
            %-  pairs:enjs:format
            :~  ['type' [%s 'ack']]
                ['id' [%s id.msg.upd]]
            ==
          ==
      ==
    ::
        %thread-created
      %-  pairs:enjs:format
      :~  ['thread-created' [%s id.upd]]
      ==
    ::
        %thread-deleted
      %-  pairs:enjs:format
      :~  ['thread-deleted' [%s id.upd]]
      ==
    ::
        %mcp-synced
      %-  pairs:enjs:format
      :~  ['mcp-synced' [%s name.upd]]
          :-  'tools'
          :-  %a
          %+  turn  tools.upd
          |=  t=tool-def
          %-  pairs:enjs:format
          :~  ['name' [%s name.t]]
              ['description' [%s description.t]]
          ==
      ==
    ::
        %config-updated
      %-  pairs:enjs:format
      :~  ['config-updated' [%b %.y]]
          ['name' [%s name.config.upd]]
          ['model' [%s model.config.upd]]
      ==
    ::
        %error
      %-  pairs:enjs:format
      :~  ['error' [%s message.upd]]
          ['thread-id' [%s thread-id.upd]]
      ==
    ==
  --
++  grad  %noun
--
