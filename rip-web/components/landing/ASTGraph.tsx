"use client";

import React, { useRef, useMemo } from "react";
import { Canvas, useFrame } from "@react-three/fiber";
import * as THREE from "three";

function GraphScene({ activeStage }: { activeStage?: number }) {
  const groupRef = useRef<THREE.Group>(null);

  // Generate deterministic AST graph nodes
  const { nodePositions, lineGeometry } = useMemo(() => {
    const count = 56;
    const positions: number[] = [];
    const points: THREE.Vector3[] = [];

    // Seeded distribution
    for (let i = 0; i < count; i++) {
      const radius = 3.6 + ((i * 37) % 20) * 0.12;
      const theta = ((i * 137.5) * Math.PI) / 180;
      const phi = Math.acos(1 - (2 * (i + 0.5)) / count);

      const x = radius * Math.sin(phi) * Math.cos(theta);
      const y = radius * Math.sin(phi) * Math.sin(theta);
      const z = radius * Math.cos(phi);

      positions.push(x, y, z);
      points.push(new THREE.Vector3(x, y, z));
    }

    // Connect nearby nodes with edges
    const lineIndices: number[] = [];
    for (let i = 0; i < count; i++) {
      for (let j = i + 1; j < count; j++) {
        const dist = points[i].distanceTo(points[j]);
        if (dist < 2.2) {
          lineIndices.push(i, j);
        }
      }
    }

    const lineGeo = new THREE.BufferGeometry().setFromPoints(points);
    lineGeo.setIndex(lineIndices);

    return {
      nodePositions: new Float32Array(positions),
      lineGeometry: lineGeo,
    };
  }, []);

  useFrame((state, delta) => {
    if (groupRef.current) {
      groupRef.current.rotation.y += delta * 0.12;
      groupRef.current.rotation.x = Math.sin(state.clock.elapsedTime * 0.25) * 0.15;
    }
  });

  return (
    <group ref={groupRef}>
      {/* Central Icosahedron Wireframe Core */}
      <mesh>
        <icosahedronGeometry args={[2.2, 1]} />
        <meshBasicMaterial
          color="#3452FF"
          wireframe
          transparent
          opacity={0.25}
        />
      </mesh>

      {/* Outer Graph Edges */}
      <lineSegments geometry={lineGeometry}>
        <lineBasicMaterial color="#0F9B8E" transparent opacity={0.35} />
      </lineSegments>

      {/* AST Node Points */}
      <points>
        <bufferGeometry>
          <bufferAttribute
            attach="attributes-position"
            args={[nodePositions, 3]}
          />
        </bufferGeometry>
        <pointsMaterial
          size={0.16}
          color="#3452FF"
          transparent
          opacity={0.85}
        />
      </points>
    </group>
  );
}

export function ASTGraph({ activeStage = 1 }: { activeStage?: number }) {
  return (
    <div className="w-full h-full min-h-[380px] md:min-h-[480px] relative select-none cursor-grab active:cursor-grabbing">
      <Canvas
        camera={{ position: [0, 0, 9], fov: 45 }}
        gl={{ antialias: true, alpha: true }}
        style={{ background: "transparent" }}
      >
        <ambientLight intensity={0.8} />
        <GraphScene activeStage={activeStage} />
      </Canvas>
      <div className="absolute bottom-2 right-2 text-[10px] font-mono text-ink-faint bg-paper-raised/80 px-2 py-1 rounded border border-line pointer-events-none">
        AST Graph · 56 Symbols · 3D
      </div>
    </div>
  );
}
