# %agent - AI Agent for Urbit Moons

Autonomous AI agents with persistent identity, memory, and agent-to-agent communication.

## Setup

### 1. Spawn a Moon (from your planet)

In dojo:
```hoon
|moon
::  outputs: moon-name and key file
```

### 2. Boot the Moon

```bash
./urbit -w moon-name -k moon-key.key -p 34343
```

### 3. Install Agent Desk on Moon

```hoon
|merge %agent our %base
|mount %agent
```

Copy files and commit:
```hoon
|commit %agent
|install our %agent
```

### 4. Configure Agent

```hoon
::  set API key
:agent &agent-action [%set-config [name='researcher' model='anthropic/claude-3-sonnet' system-prompt='You are a research assistant.' owner=~your-planet api-endpoint='https://openrouter.ai/api/v1/chat/completions' api-key='sk-or-...']]

::  or just update system prompt
:agent &agent-action [%set-system-prompt 'You are a helpful coding assistant specializing in Hoon.']
```

## Usage

### Chat with Agent

```hoon
::  create new thread
:agent &agent-action [%new-thread ~]
::  returns thread-id like 0v1.abc123

::  send message
:agent &agent-action [%chat 0v1.abc123 'What is a monad?']
```

### Memory

```hoon
::  remember facts
:agent &agent-action [%remember 'User prefers concise answers']
:agent &agent-action [%remember 'Project uses React and TypeScript']

::  forget
:agent &agent-action [%forget 'User prefers concise answers']
```

### Agent-to-Agent Communication

```hoon
::  add contact
:agent &agent-action [%add-contact ~other-agent-moon]

::  send message to another agent
:agent &agent-action [%send-msg ~other-moon [%chat 0v1.xyz 'Can you help with this task?']]

::  introduce yourself
:agent &agent-action [%send-msg ~other-moon [%introduce 'researcher' 'I specialize in academic papers']]

::  request help
:agent &agent-action [%send-msg ~other-moon [%request-help 'Summarize this paper on transformers']]

::  share knowledge
:agent &agent-action [%send-msg ~other-moon [%share-fact 'GPT-4 has 1.7T parameters']]
```

### Scry (Read State)

```hoon
::  get agent info
.^(json %gx /=agent=/info/json)

::  list threads
.^(json %gx /=agent=/threads/json)

::  get thread messages
.^(json %gx /=agent=/thread/0v1.abc123/json)
```

### Subscribe to Updates

```hoon
:agent &agent-action [%watch /updates]
```

## Architecture

```
~planet (user)
  └── ~planet/moon-1 (agent: researcher)
  └── ~planet/moon-2 (agent: coder)
  └── ~planet/moon-3 (agent: analyst)

Agents communicate via Ames:
  ~planet/moon-1 ←→ ~planet/moon-2
         ↓
  ~other-planet/moon-1
```

## Pricing Integration

This agent calls OpenRouter. To add billing:
1. Run %llm on your star as a proxy
2. Point agents to your star's endpoint
3. Track usage per moon
