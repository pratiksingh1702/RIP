"use client";

import React, { useState } from "react";
import { Eyebrow } from "@/components/shared/Eyebrow";
import { SectionWrapper } from "@/components/shared/SectionWrapper";
import { Button } from "@/components/ui/button";
import { Badge } from "@/components/ui/badge";
import { Card } from "@/components/ui/card";
import { Check, Copy, Sliders, Dices, Layers } from "lucide-react";

export default function DesignSystemPage() {
  const [copiedHex, setCopiedHex] = useState<string | null>(null);

  // Variable Type Explorer state
  const [weight, setWeight] = useState(600);
  const [size, setSize] = useState(48);
  const [spacing, setSpacing] = useState(-0.02);

  // Icon slot machine state
  const icons = [
    { name: "AST Graph", svg: "✦" },
    { name: "Context Gateway", svg: "⬡" },
    { name: "Lock Detector", svg: "⚿" },
    { name: "RBAC Filter", svg: "⛨" },
    { name: "Token Budget", svg: "◈" },
  ];
  const [slot, setSlot] = useState([icons[0], icons[1], icons[2]]);
  const [isSpinning, setIsSpinning] = useState(false);

  const spinSlotMachine = () => {
    setIsSpinning(true);
    setTimeout(() => {
      setSlot([
        icons[Math.floor(Math.random() * icons.length)],
        icons[Math.floor(Math.random() * icons.length)],
        icons[Math.floor(Math.random() * icons.length)],
      ]);
      setIsSpinning(false);
    }, 450);
  };

  const copyToClipboard = (val: string, label: string) => {
    navigator.clipboard.writeText(val);
    setCopiedHex(label);
    setTimeout(() => setCopiedHex(null), 1800);
  };

  const colorTokens = [
    { name: "Paper (Base)", varName: "--paper", hex: "#F6F4EF", bgClass: "bg-[#F6F4EF]", borderClass: "border-line" },
    { name: "Paper Raised", varName: "--paper-raised", hex: "#FFFFFF", bgClass: "bg-[#FFFFFF]", borderClass: "border-line" },
    { name: "Paper Sunken", varName: "--paper-sunken", hex: "#EEEBE3", bgClass: "bg-[#EEEBE3]", borderClass: "border-line" },
    { name: "Ink (Text)", varName: "--ink", hex: "#16171A", bgClass: "bg-[#16171A]", textWhite: true },
    { name: "Ink Muted", varName: "--ink-muted", hex: "#5B5D63", bgClass: "bg-[#5B5D63]", textWhite: true },
    { name: "Ink Faint", varName: "--ink-faint", hex: "#9A978D", bgClass: "bg-[#9A978D]", textWhite: true },
    { name: "Line (Divider)", varName: "--line", hex: "#E3E0D8", bgClass: "bg-[#E3E0D8]" },
    { name: "Line Strong", varName: "--line-strong", hex: "#CFCBBE", bgClass: "bg-[#CFCBBE]" },
    { name: "Signal (Primary)", varName: "--signal", hex: "#3452FF", bgClass: "bg-[#3452FF]", textWhite: true },
    { name: "Signal Dim", varName: "--signal-dim", hex: "#DCE3FF", bgClass: "bg-[#DCE3FF]" },
    { name: "Signal Ink", varName: "--signal-ink", hex: "#1B2E9E", bgClass: "bg-[#1B2E9E]", textWhite: true },
    { name: "Graph (AST)", varName: "--graph", hex: "#0F9B8E", bgClass: "bg-[#0F9B8E]", textWhite: true },
    { name: "Graph Dim", varName: "--graph-dim", hex: "#D7F0EC", bgClass: "bg-[#D7F0EC]" },
    { name: "Flag (Warning)", varName: "--flag", hex: "#C7791F", bgClass: "bg-[#C7791F]", textWhite: true },
    { name: "Flag Dim", varName: "--flag-dim", hex: "#F5E6D3", bgClass: "bg-[#F5E6D3]" },
  ];

  return (
    <div className="pt-24 pb-20 font-sans">
      <SectionWrapper>
        <div className="max-w-3xl mb-12">
          <Eyebrow tag="00 · design-system" label="Design Tokens & Visual Language" />
          <h1 className="font-serif text-4xl sm:text-5xl md:text-6xl text-ink font-normal tracking-tight mb-4">
            Paper-White Signal
          </h1>
          <p className="text-lg text-ink-muted leading-relaxed">
            The visual system for RIP. Grounded in source code semantics: warm paper surfaces, crisp ink typography, and single-intent signal accents. Strictly light-theme.
          </p>
        </div>

        {/* 1. Color Palette */}
        <div className="mb-16">
          <div className="flex items-center justify-between pb-4 border-b border-line mb-6">
            <h2 className="text-xl font-bold text-ink flex items-center gap-2">
              <Layers className="w-5 h-5 text-signal" />
              <span>Color System Tokens</span>
            </h2>
            <span className="font-mono text-xs text-ink-faint">Click swatch to copy CSS variable</span>
          </div>

          <div className="grid grid-cols-2 sm:grid-cols-3 md:grid-cols-5 gap-3">
            {colorTokens.map((c) => (
              <button
                key={c.varName}
                onClick={() => copyToClipboard(`var(${c.varName})`, c.varName)}
                className="group text-left p-3 rounded-md bg-paper-raised border border-line hover:border-line-strong transition-all flex flex-col gap-2 relative overflow-hidden"
              >
                <div
                  className={`w-full h-16 rounded-sm border ${c.borderClass || "border-transparent"} ${c.bgClass} flex items-end justify-end p-1.5 transition-transform group-hover:scale-[1.02]`}
                >
                  {copiedHex === c.varName ? (
                    <span className="text-[10px] font-mono bg-ink text-paper px-1 rounded flex items-center gap-1">
                      <Check className="w-2.5 h-2.5" /> Copied
                    </span>
                  ) : (
                    <Copy className={`w-3 h-3 opacity-0 group-hover:opacity-60 transition-opacity ${c.textWhite ? "text-white" : "text-ink"}`} />
                  )}
                </div>
                <div>
                  <div className="text-xs font-semibold text-ink">{c.name}</div>
                  <div className="font-mono text-[11px] text-ink-muted">{c.hex}</div>
                  <div className="font-mono text-[10px] text-ink-faint">{c.varName}</div>
                </div>
              </button>
            ))}
          </div>
        </div>

        {/* 2. Variable Type Explorer */}
        <div className="mb-16">
          <div className="flex items-center justify-between pb-4 border-b border-line mb-6">
            <h2 className="text-xl font-bold text-ink flex items-center gap-2">
              <Sliders className="w-5 h-5 text-signal" />
              <span>Variable Type Explorer</span>
            </h2>
            <span className="font-mono text-xs text-ink-faint">Live typography playground</span>
          </div>

          <Card className="p-6 md:p-8 bg-paper-raised border-line">
            <div className="grid grid-cols-1 md:grid-cols-3 gap-6 mb-8 pb-6 border-b border-line">
              <div>
                <label className="flex justify-between text-xs font-mono text-ink-muted mb-2">
                  <span>Font Weight</span>
                  <span className="text-signal font-bold">{weight}</span>
                </label>
                <input
                  type="range"
                  min="300"
                  max="900"
                  step="100"
                  value={weight}
                  onChange={(e) => setWeight(Number(e.target.value))}
                  className="w-full accent-signal cursor-pointer"
                />
              </div>

              <div>
                <label className="flex justify-between text-xs font-mono text-ink-muted mb-2">
                  <span>Font Size</span>
                  <span className="text-signal font-bold">{size}px</span>
                </label>
                <input
                  type="range"
                  min="20"
                  max="72"
                  step="2"
                  value={size}
                  onChange={(e) => setSize(Number(e.target.value))}
                  className="w-full accent-signal cursor-pointer"
                />
              </div>

              <div>
                <label className="flex justify-between text-xs font-mono text-ink-muted mb-2">
                  <span>Letter Spacing</span>
                  <span className="text-signal font-bold">{spacing}em</span>
                </label>
                <input
                  type="range"
                  min="-0.08"
                  max="0.12"
                  step="0.01"
                  value={spacing}
                  onChange={(e) => setSpacing(Number(e.target.value))}
                  className="w-full accent-signal cursor-pointer"
                />
              </div>
            </div>

            <div
              className="text-ink transition-all overflow-hidden text-center py-6 bg-paper-sunken/40 rounded border border-line"
              style={{
                fontWeight: weight,
                fontSize: `${size}px`,
                letterSpacing: `${spacing}em`,
                lineHeight: 1.1,
              }}
            >
              Repository Intelligence Platform
            </div>
            <div className="mt-4 flex items-center justify-between text-xs font-mono text-ink-faint">
              <span>Specimen: Inter Variable UI Face</span>
              <span>Tokens: --font-sans</span>
            </div>
          </Card>
        </div>

        {/* 3. Icon Slot Machine */}
        <div className="mb-16">
          <div className="flex items-center justify-between pb-4 border-b border-line mb-6">
            <h2 className="text-xl font-bold text-ink flex items-center gap-2">
              <Dices className="w-5 h-5 text-signal" />
              <span>Icon Slot Machine</span>
            </h2>
            <Button size="sm" variant="secondary" onClick={spinSlotMachine} disabled={isSpinning}>
              <span>Spin Combination</span>
            </Button>
          </div>

          <Card className="p-8 text-center bg-paper-raised">
            <div className="flex justify-center items-center gap-6 mb-6">
              {slot.map((s, idx) => (
                <div
                  key={idx}
                  className={`w-24 h-24 rounded-lg bg-paper-sunken border border-line flex flex-col items-center justify-center transition-all ${
                    isSpinning ? "scale-95 blur-xs opacity-50" : "scale-100 opacity-100"
                  }`}
                >
                  <span className="text-3xl text-signal font-mono mb-1">{s.svg}</span>
                  <span className="text-[10px] font-mono text-ink-muted">{s.name}</span>
                </div>
              ))}
            </div>
            <p className="text-xs font-mono text-ink-muted">
              Current Stack: <span className="text-signal font-semibold">{slot.map((s) => s.name).join(" · ")}</span>
            </p>
          </Card>
        </div>

        {/* 4. Component Gallery */}
        <div>
          <div className="pb-4 border-b border-line mb-6">
            <h2 className="text-xl font-bold text-ink">Component Primitives</h2>
          </div>

          <div className="grid grid-cols-1 md:grid-cols-2 gap-6">
            <Card>
              <h3 className="font-mono text-xs uppercase tracking-wider text-ink-muted mb-4">
                // Buttons & States
              </h3>
              <div className="flex flex-wrap gap-3 items-center mb-4">
                <Button variant="primary">Primary Signal</Button>
                <Button variant="secondary">Secondary Paper</Button>
                <Button variant="outline">Outline</Button>
                <Button variant="ghost">Ghost</Button>
              </div>
              <div className="flex flex-wrap gap-3 items-center">
                <Button size="sm" variant="primary">Small</Button>
                <Button size="md" variant="primary">Medium</Button>
                <Button size="lg" variant="primary">Large</Button>
              </div>
            </Card>

            <Card>
              <h3 className="font-mono text-xs uppercase tracking-wider text-ink-muted mb-4">
                // Semantic Badges
              </h3>
              <div className="flex flex-wrap gap-2 items-center">
                <Badge variant="signal">Signal Active</Badge>
                <Badge variant="graph">AST Parsed</Badge>
                <Badge variant="flag">Conflict Lock</Badge>
                <Badge variant="default">Session ID</Badge>
                <Badge variant="outline">Trailing 12mo</Badge>
              </div>
            </Card>
          </div>
        </div>
      </SectionWrapper>
    </div>
  );
}
