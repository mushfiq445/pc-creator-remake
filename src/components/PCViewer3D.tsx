import { useRef, useState } from 'react';
import { useFrame } from '@react-three/fiber';
import { useAssemblyStore } from '../store/assemblyStore';
import type { AssemblyStep } from '../store/assemblyStore';
import { audioEngine } from '../engine/audio';
import * as THREE from 'three';

function Hotspot({
  position,
  targetStep,
  currentStep,
  handleHotspotClick
}: {
  position: [number, number, number];
  targetStep: AssemblyStep;
  currentStep: AssemblyStep;
  handleHotspotClick: (step: AssemblyStep) => void;
}) {
  const [hovered, setHovered] = useState(false);

  if (currentStep !== targetStep) return null;

  return (
    <mesh
      position={position}
      onClick={(e) => { e.stopPropagation(); handleHotspotClick(targetStep); }}
      onPointerOver={() => setHovered(true)}
      onPointerOut={() => setHovered(false)}
    >
      <sphereGeometry args={[0.3, 16, 16]} />
      <meshStandardMaterial
        color={hovered ? '#10b981' : '#f59e0b'}
        emissive={hovered ? '#10b981' : '#f59e0b'}
        emissiveIntensity={1}
        transparent opacity={0.8}
      />
    </mesh>
  );
}

export function PCViewer3D() {
  const { currentStep, advanceStep, inventory, isPoweredOn, rgbMode, rgbColor } = useAssemblyStore();

  // Base case geometry references
  const fanRefs = useRef<THREE.Mesh[]>([]);

  // Trigger step advancement
  const handleHotspotClick = (stepTarget: AssemblyStep) => {
    if (currentStep === stepTarget) {
      audioEngine.playClick();

      // Simulate mechanics depending on the step
      if (stepTarget === 'INSTALL_MOTHERBOARD') audioEngine.playScrew();
      if (stepTarget === 'INSTALL_CPU') audioEngine.playClick();
      if (stepTarget === 'INSTALL_GPU') audioEngine.playScrew();
      if (stepTarget === 'BOOT_OS') {
        audioEngine.playBiosBeep();
        useAssemblyStore.getState().togglePower();
        setTimeout(() => {
          if (useAssemblyStore.getState().isPoweredOn) {
             audioEngine.startFan();
          } else {
             audioEngine.stopFan();
          }
        }, 500);
      }

      advanceStep();
    }
  };

  // RGB Fan Logic
  useFrame(({ clock }) => {
    if (!isPoweredOn) {
      fanRefs.current.forEach(fan => {
        if (fan) (fan.material as THREE.MeshStandardMaterial).emissiveIntensity = 0;
      });
      return;
    }

    const t = clock.getElapsedTime();
    let r=0, g=0, b=0;

    if (rgbMode === 'Static') {
      const col = new THREE.Color(rgbColor);
      r = col.r; g = col.g; b = col.b;
    } else if (rgbMode === 'Breathing') {
      const col = new THREE.Color(rgbColor);
      const intensity = (Math.sin(t * 2) + 1) / 2; // 0 to 1
      r = col.r * intensity; g = col.g * intensity; b = col.b * intensity;
    } else if (rgbMode === 'Rainbow Cycle') {
      r = (Math.sin(t) + 1) / 2;
      g = (Math.sin(t + 2) + 1) / 2;
      b = (Math.sin(t + 4) + 1) / 2;
    }

    fanRefs.current.forEach(fan => {
      if (fan) {
        const mat = fan.material as THREE.MeshStandardMaterial;
        mat.emissive.setRGB(r, g, b);
        mat.emissiveIntensity = 2; // bloom effect intensity
        // Spin fan
        fan.rotation.z += 0.1;
      }
    });
  });

  const stepsOrder = [
    'SELECT_CASE', 'INSTALL_MOTHERBOARD', 'INSTALL_CPU', 'APPLY_THERMAL_PASTE',
    'INSTALL_COOLER', 'INSTALL_RAM', 'INSTALL_GPU', 'INSTALL_PSU', 'BOOT_OS'
  ];

  const stepIndex = stepsOrder.indexOf(currentStep);
  const hasCase = inventory.caseId !== null || stepIndex >= 1;
  const hasMob = stepIndex >= 2;
  const hasCpu = stepIndex >= 3;
  const hasPaste = stepIndex >= 4;
  const hasCooler = stepIndex >= 5;
  const hasRam = stepIndex >= 6;
  const hasGpu = stepIndex >= 7;
  const hasPsu = stepIndex >= 8;

  return (
    <group position={[0, -2, 0]}>
      {/* Lighting */}
      <ambientLight intensity={0.5} />
      <pointLight position={[5, 5, 5]} intensity={1} />
      <directionalLight position={[-5, 5, 2]} intensity={0.5} />

      {/* Case Outline (if selected) */}
      {hasCase && (
        <group>
          {/* Main Chassis Body */}
          <mesh position={[0, 2.5, 0]} castShadow receiveShadow>
            <boxGeometry args={[3, 5, 5]} />
            <meshStandardMaterial color="#1f2937" metalness={0.8} roughness={0.2} />
          </mesh>
          {/* Glass Panel */}
          <mesh position={[1.51, 2.5, 0]}>
            <planeGeometry args={[5, 5]} />
            <meshPhysicalMaterial
              color="#ffffff"
              transmission={0.9}
              opacity={1}
              metalness={0.1}
              roughness={0.05}
              ior={1.5}
              thickness={0.1}
            />
          </mesh>

          {/* RGB Fans */}
          <group position={[0, 4, 2.4]}>
            <mesh ref={(el) => { if(el) fanRefs.current[0] = el; }}>
              <cylinderGeometry args={[0.4, 0.4, 0.1, 16]} />
              <meshStandardMaterial color="#111" emissive="#000" />
            </mesh>
          </group>
          <group position={[0, 2.5, 2.4]}>
            <mesh ref={(el) => { if(el) fanRefs.current[1] = el; }}>
              <cylinderGeometry args={[0.4, 0.4, 0.1, 16]} />
              <meshStandardMaterial color="#111" emissive="#000" />
            </mesh>
          </group>
          <group position={[0, 1, 2.4]}>
            <mesh ref={(el) => { if(el) fanRefs.current[2] = el; }}>
              <cylinderGeometry args={[0.4, 0.4, 0.1, 16]} />
              <meshStandardMaterial color="#111" emissive="#000" />
            </mesh>
          </group>

          <Hotspot position={[0.5, 2.5, 0]} targetStep="INSTALL_MOTHERBOARD" currentStep={currentStep} handleHotspotClick={handleHotspotClick} />
        </group>
      )}

      {/* Motherboard */}
      {hasMob && (
        <group position={[1.2, 2.5, -0.5]} rotation={[0, -Math.PI / 2, 0]}>
          <mesh castShadow>
            <boxGeometry args={[3, 4, 0.1]} />
            <meshStandardMaterial color="#0f172a" roughness={0.7} />
          </mesh>
          <Hotspot position={[0, 1, 0.2]} targetStep="INSTALL_CPU" currentStep={currentStep} handleHotspotClick={handleHotspotClick} />
        </group>
      )}

      {/* CPU */}
      {hasCpu && (
        <group position={[1.1, 3.5, -0.5]} rotation={[0, -Math.PI / 2, 0]}>
          <mesh castShadow>
            <boxGeometry args={[0.5, 0.5, 0.1]} />
            <meshStandardMaterial color="#d1d5db" metalness={0.9} roughness={0.1} />
          </mesh>
          <Hotspot position={[0, 0, 0.2]} targetStep="APPLY_THERMAL_PASTE" currentStep={currentStep} handleHotspotClick={handleHotspotClick} />
        </group>
      )}

      {/* Thermal Paste */}
      {hasPaste && (
        <group position={[1.05, 3.5, -0.5]} rotation={[0, -Math.PI / 2, 0]}>
          <mesh>
            <cylinderGeometry args={[0.1, 0.1, 0.05, 16]} />
            <meshStandardMaterial color="#9ca3af" roughness={0.9} />
          </mesh>
          <Hotspot position={[0, 0, 0.3]} targetStep="INSTALL_COOLER" currentStep={currentStep} handleHotspotClick={handleHotspotClick} />
        </group>
      )}

      {/* CPU Cooler */}
      {hasCooler && (
        <group position={[0.8, 3.5, -0.5]} rotation={[0, -Math.PI / 2, 0]}>
          <mesh castShadow>
            <cylinderGeometry args={[0.6, 0.6, 0.4, 16]} />
            <meshStandardMaterial color="#374151" metalness={0.5} roughness={0.5} />
          </mesh>
          <mesh position={[0, 0.2, 0]} ref={(el) => { if(el) fanRefs.current[3] = el; }}>
            <cylinderGeometry args={[0.5, 0.5, 0.1, 16]} />
            <meshStandardMaterial color="#111" emissive="#000" />
          </mesh>
          <Hotspot position={[1, -1, 0]} targetStep="INSTALL_RAM" currentStep={currentStep} handleHotspotClick={handleHotspotClick} />
        </group>
      )}

      {/* RAM */}
      {hasRam && (
        <group position={[1.1, 3.5, 0.2]} rotation={[0, -Math.PI / 2, 0]}>
          <mesh castShadow>
            <boxGeometry args={[0.1, 1.2, 0.2]} />
            <meshStandardMaterial color="#1e293b" />
          </mesh>
          <mesh castShadow position={[0.2, 0, 0]}>
            <boxGeometry args={[0.1, 1.2, 0.2]} />
            <meshStandardMaterial color="#1e293b" />
          </mesh>
          <Hotspot position={[-1, -2, -0.5]} targetStep="INSTALL_GPU" currentStep={currentStep} handleHotspotClick={handleHotspotClick} />
        </group>
      )}

      {/* GPU */}
      {hasGpu && (
        <group position={[0.5, 1.5, -0.5]} rotation={[0, -Math.PI / 2, 0]}>
          <mesh castShadow>
            <boxGeometry args={[2.5, 1, 0.4]} />
            <meshStandardMaterial color="#334155" metalness={0.6} roughness={0.4} />
          </mesh>
          <Hotspot position={[0, -1, 0]} targetStep="INSTALL_PSU" currentStep={currentStep} handleHotspotClick={handleHotspotClick} />
        </group>
      )}

      {/* PSU */}
      {hasPsu && (
        <group position={[0, 0.5, -1.5]} rotation={[0, -Math.PI / 2, 0]}>
          <mesh castShadow>
            <boxGeometry args={[1.5, 1, 1.5]} />
            <meshStandardMaterial color="#0f172a" metalness={0.8} roughness={0.3} />
          </mesh>
          {currentStep === 'BOOT_OS' && (
             <Hotspot position={[-0.5, 2.5, 2]} targetStep="BOOT_OS" currentStep={currentStep} handleHotspotClick={handleHotspotClick} />
          )}
        </group>
      )}
    </group>
  );
}
