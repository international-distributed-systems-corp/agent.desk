import React, { useState, useEffect, useRef } from 'react'
import Urbit from '@urbit/http-api'

const api = new Urbit('', '', 'agent')
api.ship = window.ship

export default function App() {
  const [view, setView] = useState('chat')
  const [threads, setThreads] = useState([])
  const [currentThread, setCurrentThread] = useState(null)
  const [messages, setMessages] = useState([])
  const [input, setInput] = useState('')
  const [loading, setLoading] = useState(false)
  const [config, setConfig] = useState(null)
  const [mcpServers, setMcpServers] = useState([])
  const [connected, setConnected] = useState(false)
  const messagesEnd = useRef(null)

  useEffect(() => {
    const init = async () => {
      try {
        await api.connect()
        setConnected(true)

        // Subscribe to updates
        api.subscribe({
          app: 'agent',
          path: '/updates',
          event: (data) => {
            if (data.response && data['thread-id'] === currentThread) {
              setMessages(m => [...m, { role: 'assistant', content: data.response }])
              setLoading(false)
            }
            if (data['thread-created']) {
              loadThreads()
            }
            if (data.error) {
              setLoading(false)
            }
          }
        })

        loadThreads()
        loadConfig()
        loadMcpServers()
      } catch (e) {
        console.error('Connection failed:', e)
      }
    }
    init()
  }, [])

  useEffect(() => {
    messagesEnd.current?.scrollIntoView({ behavior: 'smooth' })
  }, [messages])

  const loadThreads = async () => {
    const result = await api.scry({ app: 'agent', path: '/threads' })
    setThreads(result || [])
  }

  const loadConfig = async () => {
    const result = await api.scry({ app: 'agent', path: '/config' })
    setConfig(result)
  }

  const loadMcpServers = async () => {
    const result = await api.scry({ app: 'agent', path: '/mcp-servers' })
    setMcpServers(result || [])
  }

  const loadThread = async (id) => {
    setCurrentThread(id)
    const result = await api.scry({ app: 'agent', path: `/thread/${id}` })
    setMessages(result || [])
  }

  const newThread = async () => {
    await api.poke({ app: 'agent', mark: 'agent-action', json: { 'new-thread': null } })
    loadThreads()
  }

  const sendMessage = async () => {
    if (!input.trim() || !currentThread) return

    const content = input.trim()
    setInput('')
    setMessages(m => [...m, { role: 'user', content }])
    setLoading(true)

    await api.poke({
      app: 'agent',
      mark: 'agent-action',
      json: { chat: { 'thread-id': currentThread, content } }
    })
  }

  const registerMcp = async (e) => {
    e.preventDefault()
    const form = e.target
    await api.poke({
      app: 'agent',
      mark: 'agent-action',
      json: {
        'register-mcp': {
          name: form.name.value,
          endpoint: form.endpoint.value,
          transport: 'http'
        }
      }
    })
    form.reset()
    loadMcpServers()
  }

  const syncMcp = async (name) => {
    await api.poke({
      app: 'agent',
      mark: 'agent-action',
      json: { 'sync-mcp': name }
    })
    setTimeout(loadMcpServers, 1000)
  }

  return (
    <div style={styles.container}>
      {/* Header */}
      <header style={styles.header}>
        <div style={styles.logo}>
          <span style={styles.dot} />
          <span>{config?.name || 'agent'}</span>
        </div>
        <nav style={styles.nav}>
          {['chat', 'mcp', 'config'].map(v => (
            <button
              key={v}
              onClick={() => setView(v)}
              style={{
                ...styles.navBtn,
                opacity: view === v ? 1 : 0.5
              }}
            >
              {v}
            </button>
          ))}
        </nav>
        <div style={styles.status}>
          <span style={{
            ...styles.statusDot,
            background: connected ? '#10b981' : '#ef4444'
          }} />
        </div>
      </header>

      {/* Main */}
      <main style={styles.main}>
        {view === 'chat' && (
          <div style={styles.chatLayout}>
            {/* Threads */}
            <aside style={styles.sidebar}>
              <button onClick={newThread} style={styles.newBtn}>+ new</button>
              {threads.map(t => (
                <button
                  key={t.id}
                  onClick={() => loadThread(t.id)}
                  style={{
                    ...styles.threadBtn,
                    background: currentThread === t.id ? '#1a1a1a' : 'transparent'
                  }}
                >
                  {t.id.slice(0, 8)}...
                </button>
              ))}
            </aside>

            {/* Messages */}
            <div style={styles.chat}>
              <div style={styles.messages}>
                {messages.map((m, i) => (
                  <div key={i} style={{
                    ...styles.message,
                    alignSelf: m.role === 'user' ? 'flex-end' : 'flex-start',
                    background: m.role === 'user' ? '#1e3a5f' : '#1a1a1a'
                  }}>
                    {m.toolCalls && (
                      <div style={styles.toolBadge}>
                        {m.toolCalls.map(tc => tc.name).join(', ')}
                      </div>
                    )}
                    <pre style={styles.messageText}>{m.content}</pre>
                  </div>
                ))}
                {loading && (
                  <div style={styles.loading}>
                    <span style={styles.pulse} />
                  </div>
                )}
                <div ref={messagesEnd} />
              </div>

              {/* Input */}
              <div style={styles.inputWrap}>
                <input
                  value={input}
                  onChange={e => setInput(e.target.value)}
                  onKeyDown={e => e.key === 'Enter' && sendMessage()}
                  placeholder={currentThread ? 'message...' : 'select a thread'}
                  disabled={!currentThread}
                  style={styles.input}
                />
                <button onClick={sendMessage} style={styles.sendBtn}>
                  <Arrow />
                </button>
              </div>
            </div>
          </div>
        )}

        {view === 'mcp' && (
          <div style={styles.panel}>
            <h2 style={styles.h2}>MCP Servers</h2>

            <form onSubmit={registerMcp} style={styles.form}>
              <input name="name" placeholder="name" style={styles.formInput} required />
              <input name="endpoint" placeholder="http://..." style={styles.formInput} required />
              <button type="submit" style={styles.formBtn}>register</button>
            </form>

            <div style={styles.list}>
              {mcpServers.map(s => (
                <div key={s.name} style={styles.listItem}>
                  <div>
                    <strong>{s.name}</strong>
                    <span style={styles.meta}>{s.toolCount} tools</span>
                  </div>
                  <button onClick={() => syncMcp(s.name)} style={styles.smallBtn}>
                    sync
                  </button>
                </div>
              ))}
              {mcpServers.length === 0 && (
                <p style={styles.empty}>no servers registered</p>
              )}
            </div>
          </div>
        )}

        {view === 'config' && config && (
          <div style={styles.panel}>
            <h2 style={styles.h2}>Configuration</h2>
            <div style={styles.configGrid}>
              {Object.entries(config).map(([k, v]) => (
                <div key={k} style={styles.configItem}>
                  <span style={styles.configKey}>{k}</span>
                  <span style={styles.configVal}>{String(v).slice(0, 50)}</span>
                </div>
              ))}
            </div>
          </div>
        )}
      </main>
    </div>
  )
}

const Arrow = () => (
  <svg width="16" height="16" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="2">
    <path d="M5 12h14M12 5l7 7-7 7" />
  </svg>
)

const styles = {
  container: {
    minHeight: '100vh',
    display: 'flex',
    flexDirection: 'column',
  },
  header: {
    display: 'flex',
    alignItems: 'center',
    justifyContent: 'space-between',
    padding: '12px 20px',
    borderBottom: '1px solid #222',
  },
  logo: {
    display: 'flex',
    alignItems: 'center',
    gap: '8px',
    fontSize: '14px',
    fontWeight: '500',
  },
  dot: {
    width: '8px',
    height: '8px',
    borderRadius: '50%',
    background: '#6366f1',
  },
  nav: {
    display: 'flex',
    gap: '4px',
  },
  navBtn: {
    background: 'none',
    border: 'none',
    color: '#e0e0e0',
    padding: '6px 12px',
    cursor: 'pointer',
    fontSize: '12px',
    textTransform: 'lowercase',
  },
  status: {
    display: 'flex',
    alignItems: 'center',
  },
  statusDot: {
    width: '6px',
    height: '6px',
    borderRadius: '50%',
  },
  main: {
    flex: 1,
    display: 'flex',
    overflow: 'hidden',
  },
  chatLayout: {
    flex: 1,
    display: 'flex',
  },
  sidebar: {
    width: '160px',
    borderRight: '1px solid #222',
    padding: '12px',
    display: 'flex',
    flexDirection: 'column',
    gap: '4px',
    overflow: 'auto',
  },
  newBtn: {
    background: '#1a1a1a',
    border: '1px solid #333',
    color: '#e0e0e0',
    padding: '8px',
    cursor: 'pointer',
    fontSize: '11px',
    marginBottom: '8px',
  },
  threadBtn: {
    background: 'none',
    border: 'none',
    color: '#888',
    padding: '6px 8px',
    cursor: 'pointer',
    fontSize: '10px',
    textAlign: 'left',
    fontFamily: 'monospace',
  },
  chat: {
    flex: 1,
    display: 'flex',
    flexDirection: 'column',
  },
  messages: {
    flex: 1,
    padding: '20px',
    overflow: 'auto',
    display: 'flex',
    flexDirection: 'column',
    gap: '12px',
  },
  message: {
    maxWidth: '70%',
    padding: '10px 14px',
    borderRadius: '8px',
  },
  messageText: {
    margin: 0,
    whiteSpace: 'pre-wrap',
    fontFamily: 'inherit',
    fontSize: '13px',
    lineHeight: '1.5',
  },
  toolBadge: {
    fontSize: '10px',
    color: '#6366f1',
    marginBottom: '6px',
    fontFamily: 'monospace',
  },
  loading: {
    alignSelf: 'flex-start',
    padding: '12px',
  },
  pulse: {
    display: 'inline-block',
    width: '8px',
    height: '8px',
    borderRadius: '50%',
    background: '#6366f1',
    animation: 'pulse 1.5s ease-in-out infinite',
  },
  inputWrap: {
    display: 'flex',
    padding: '12px 20px',
    borderTop: '1px solid #222',
    gap: '8px',
  },
  input: {
    flex: 1,
    background: '#111',
    border: '1px solid #333',
    color: '#e0e0e0',
    padding: '10px 14px',
    fontSize: '13px',
    outline: 'none',
  },
  sendBtn: {
    background: '#6366f1',
    border: 'none',
    color: 'white',
    padding: '10px 14px',
    cursor: 'pointer',
    display: 'flex',
    alignItems: 'center',
  },
  panel: {
    flex: 1,
    padding: '24px',
    maxWidth: '600px',
  },
  h2: {
    fontSize: '14px',
    fontWeight: '500',
    marginBottom: '20px',
    textTransform: 'lowercase',
  },
  form: {
    display: 'flex',
    gap: '8px',
    marginBottom: '24px',
  },
  formInput: {
    flex: 1,
    background: '#111',
    border: '1px solid #333',
    color: '#e0e0e0',
    padding: '8px 12px',
    fontSize: '12px',
    outline: 'none',
  },
  formBtn: {
    background: '#1a1a1a',
    border: '1px solid #333',
    color: '#e0e0e0',
    padding: '8px 16px',
    cursor: 'pointer',
    fontSize: '11px',
  },
  list: {
    display: 'flex',
    flexDirection: 'column',
    gap: '8px',
  },
  listItem: {
    display: 'flex',
    justifyContent: 'space-between',
    alignItems: 'center',
    padding: '12px',
    background: '#111',
    border: '1px solid #222',
  },
  meta: {
    fontSize: '10px',
    color: '#666',
    marginLeft: '8px',
  },
  smallBtn: {
    background: 'none',
    border: '1px solid #333',
    color: '#888',
    padding: '4px 8px',
    cursor: 'pointer',
    fontSize: '10px',
  },
  empty: {
    color: '#555',
    fontSize: '12px',
  },
  configGrid: {
    display: 'flex',
    flexDirection: 'column',
    gap: '12px',
  },
  configItem: {
    display: 'flex',
    flexDirection: 'column',
    gap: '4px',
  },
  configKey: {
    fontSize: '10px',
    color: '#666',
    textTransform: 'lowercase',
  },
  configVal: {
    fontSize: '12px',
    fontFamily: 'monospace',
    color: '#e0e0e0',
  },
}
