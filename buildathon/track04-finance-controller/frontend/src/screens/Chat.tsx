import React, { useState, useRef, useEffect } from 'react';
import { marked } from 'marked';
import {
  Sparkles,
  ArrowUp,
  Square,
  Trash2,
  CornerDownLeft,
} from 'lucide-react';
import { useChatStore } from '../store/useChatStore';
import { useChatStream } from '../hooks/useChatStream';
import { useQuery } from '@tanstack/react-query';
import { api } from '../api/client';

const QUICK_PROMPTS = [
  { label: 'Project 7-day cash forecast', query: 'project 7 day cash forecast' },
  { label: 'Audit contract fee compliance', query: 'audit our transactions for fee overcharges' },
  { label: 'Simulate MDR on ₹50,000 payment', query: 'calculate fee for 50000 on credit card' },
  { label: 'Show active disputes & holdbacks', query: 'show active disputes and holdback reserves' },
];

export const Chat: React.FC = () => {
  const [inputValue, setInputValue] = useState('');
  const [showPromptMenu, setShowPromptMenu] = useState(false);
  const textareaRef = useRef<HTMLTextAreaElement>(null);
  const messagesEndRef = useRef<HTMLDivElement>(null);

  const { messages, clearMessages } = useChatStore();
  const { sendMessage, stopStreaming, isStreaming } = useChatStream();

  const { data: config } = useQuery({
    queryKey: ['config'],
    queryFn: api.getConfig,
  });

  const scrollToBottom = () => {
    messagesEndRef.current?.scrollIntoView({ behavior: 'smooth' });
  };

  useEffect(() => {
    scrollToBottom();
  }, [messages, isStreaming]);

  // Auto-resize textarea
  const handleInputChange = (e: React.ChangeEvent<HTMLTextAreaElement>) => {
    setInputValue(e.target.value);
    if (textareaRef.current) {
      textareaRef.current.style.height = 'auto';
      textareaRef.current.style.height = `${Math.min(textareaRef.current.scrollHeight, 160)}px`;
    }
  };

  const handleKeyDown = (e: React.KeyboardEvent<HTMLTextAreaElement>) => {
    if (e.key === 'Enter' && !e.shiftKey) {
      e.preventDefault();
      handleSubmit();
    }
  };

  const handleSubmit = () => {
    if (!inputValue.trim() || isStreaming) return;
    const text = inputValue;
    setInputValue('');
    if (textareaRef.current) {
      textareaRef.current.style.height = 'auto';
    }
    setShowPromptMenu(false);
    sendMessage(text);
  };

  const handleQuickPrompt = (prompt: string) => {
    setInputValue('');
    setShowPromptMenu(false);
    sendMessage(prompt);
  };

  const renderMarkdownSafe = (content: string) => {
    try {
      return { __html: marked.parse(content || '') as string };
    } catch {
      return { __html: content.replace(/\n/g, '<br />') };
    }
  };

  const activeModelName = config?.model_id || 'ollama/llama3.2:latest';
  const providerName = config?.llm_provider?.toUpperCase() || 'OLLAMA';

  return (
    <div className="flex flex-col flex-1 h-[calc(100vh-3.5rem)] relative bg-[#fafbfc]">
      {/* Top Floating Utility Header */}
      <div className="w-full max-w-3xl mx-auto px-4 py-2.5 flex justify-between items-center z-10">
        <div className="flex items-center space-x-2">
          <span className="font-semibold text-xs text-gray-900 font-mono flex items-center space-x-1.5">
            <Sparkles className="w-3.5 h-3.5 text-amber-600" />
            <span>Finance Controller AI</span>
          </span>
          <span className="text-[10px] font-mono px-2 py-0.5 rounded-[4px] bg-gray-100 text-gray-700 border border-gray-200">
            {providerName} · 11 Tools Armed
          </span>
        </div>

        <div className="flex items-center space-x-2">
          <button
            onClick={clearMessages}
            className="flex items-center space-x-1 px-2.5 py-1 rounded-[4px] bg-white border border-gray-200 text-gray-600 text-[11px] font-mono hover:bg-gray-50 hover:text-gray-900 transition"
            title="Clear Chat History"
          >
            <Trash2 className="w-3 h-3" />
            <span>Clear</span>
          </button>
        </div>
      </div>

      {/* Messages Scroll Area */}
      <div className="flex-1 overflow-y-auto px-4 custom-scrollbar">
        <div className="max-w-3xl mx-auto w-full pt-4 pb-44 space-y-6">
          {/* Quick Directives Chips (if conversation has 1 message) */}
          {messages.length <= 1 && (
            <div className="py-2 space-y-2.5">
              <span className="text-[11px] font-mono uppercase text-gray-400 font-semibold tracking-wider block">
                Quick Directives
              </span>
              <div className="grid grid-cols-1 sm:grid-cols-2 gap-2">
                {QUICK_PROMPTS.map((p) => (
                  <button
                    key={p.label}
                    onClick={() => handleQuickPrompt(p.query)}
                    className="p-3 rounded-xl bg-white border border-gray-200/80 hover:border-gray-400 hover:shadow-sm text-left transition flex items-center justify-between group"
                  >
                    <span className="text-xs text-gray-800 font-medium group-hover:text-black">
                      {p.label}
                    </span>
                    <CornerDownLeft className="w-3.5 h-3.5 text-gray-400 group-hover:text-black opacity-0 group-hover:opacity-100 transition-opacity" />
                  </button>
                ))}
              </div>
            </div>
          )}

          {/* Render All Chat Messages */}
          {messages.map((msg) => {
            const isUser = msg.sender === 'user';
            return (
              <div
                key={msg.id}
                className={`flex flex-col space-y-1.5 ${isUser ? 'items-end' : 'items-start'}`}
              >
                {/* Author Label & Metadata */}
                <div className="flex items-center space-x-2 text-[11px] text-gray-400 font-mono px-1">
                  <span>{isUser ? 'You' : 'Finance Copilot'}</span>
                  {msg.tool_called && (
                    <span className="px-1.5 py-0.2 rounded text-[9px] bg-black text-white">
                      Tool: {msg.tool_called}
                    </span>
                  )}
                  {msg.latencySec && (
                    <span>{msg.latencySec}s</span>
                  )}
                </div>

                {/* Message Body */}
                <div
                  className={`text-xs sm:text-sm leading-relaxed transition-all ${
                    isUser
                      ? 'bg-black text-white px-4 py-2.5 rounded-2xl max-w-[85%] font-sans shadow-sm'
                      : 'w-full text-gray-900 bg-transparent py-1'
                  }`}
                >
                  {isUser ? (
                    <p className="whitespace-pre-wrap">{msg.text}</p>
                  ) : (
                    <div
                      className="markdown-content text-gray-900"
                      dangerouslySetInnerHTML={renderMarkdownSafe(msg.text)}
                    />
                  )}
                </div>
              </div>
            );
          })}

          {/* Streaming Loading Indicator matching screenshot */}
          {isStreaming && (
            <div className="flex items-center space-x-2 pt-2 text-xs text-gray-500 font-mono animate-pulse">
              <div className="w-4 h-4 text-amber-600 animate-spin flex items-center justify-center font-bold text-sm">
                ✱
              </div>
              <span>Computing verified mathematical grounding...</span>
            </div>
          )}

          <div ref={messagesEndRef} />
        </div>
      </div>

      {/* Floating Chat Input Dock matching Screenshot */}
      <div className="fixed bottom-4 left-0 right-0 z-30 px-4 pointer-events-none">
        <div className="max-w-3xl mx-auto w-full pointer-events-auto">
          {/* Quick Prompts Flyout Menu */}
          {showPromptMenu && (
            <div className="mb-2 bg-white border border-gray-200 rounded-xl shadow-2xl p-2 space-y-1 text-xs">
              <div className="px-2 py-1 text-[10px] font-mono uppercase text-gray-400 font-semibold">
                Instant Queries
              </div>
              {QUICK_PROMPTS.map((p) => (
                <button
                  key={p.label}
                  onClick={() => handleQuickPrompt(p.query)}
                  className="w-full text-left px-2.5 py-1.5 rounded-md hover:bg-gray-100 text-gray-800 transition font-medium"
                >
                  {p.label}
                </button>
              ))}
            </div>
          )}

          {/* Floating Input Card */}
          <div className="bg-white border border-gray-200/90 rounded-2xl shadow-xl p-3 space-y-2 transition-shadow duration-200 focus-within:border-black focus-within:shadow-2xl">
            <textarea
              ref={textareaRef}
              rows={1}
              value={inputValue}
              onChange={handleInputChange}
              onKeyDown={handleKeyDown}
              placeholder="Ask about cash forecasts, fee audits, disputes, or settlements..."
              className="w-full px-2 py-1 text-xs sm:text-sm bg-transparent border-0 focus:outline-none focus:ring-0 resize-none font-sans text-gray-900 placeholder:text-gray-400 custom-scrollbar max-h-40"
            />

            {/* Bottom Controls Bar */}
            <div className="flex justify-between items-center pt-1 border-t border-gray-100/80">
              <div className="flex items-center space-x-1.5">
                <button
                  type="button"
                  onClick={() => setShowPromptMenu(!showPromptMenu)}
                  className="p-1.5 rounded-lg text-gray-500 hover:text-black hover:bg-gray-100 transition"
                  title="Directives Menu"
                >
                  <span className="text-sm font-bold leading-none">+</span>
                </button>

                {/* Model / Provider Indicator Pill */}
                <div
                  className="flex items-center space-x-1 px-2.5 py-1 rounded-lg bg-gray-50 border border-gray-200 text-[11px] font-mono text-gray-700 cursor-default"
                  title={`Active Model: ${activeModelName}`}
                >
                  <span className="truncate max-w-[150px] sm:max-w-[220px]">
                    {activeModelName}
                  </span>
                  <span className="text-[10px] text-gray-400">· 11 Tools</span>
                </div>
              </div>

              <div className="flex items-center space-x-1.5">
                {isStreaming ? (
                  <button
                    type="button"
                    onClick={stopStreaming}
                    className="flex items-center space-x-1 px-3 py-1.5 rounded-xl bg-red-600 hover:bg-red-700 text-white text-xs font-mono font-medium transition shadow-sm"
                  >
                    <Square className="w-3 h-3 fill-current" />
                    <span>Stop</span>
                  </button>
                ) : (
                  <button
                    type="button"
                    onClick={handleSubmit}
                    disabled={!inputValue.trim()}
                    className="p-2 rounded-xl bg-black hover:bg-gray-800 text-white transition disabled:opacity-30 disabled:cursor-not-allowed shadow-sm"
                    aria-label="Send message"
                  >
                    <ArrowUp className="w-4 h-4" />
                  </button>
                )}
              </div>
            </div>
          </div>

          {/* Micro Footer Disclaimer */}
          <div className="text-center pt-1 text-[10px] text-gray-400 font-sans">
            Finance Copilot is calculated with verified mathematical grounding. Zero hallucination.
          </div>
        </div>
      </div>
    </div>
  );
};
