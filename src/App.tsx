import { useMemo, useEffect } from 'react';
import { Canvas } from '@react-three/fiber';
import { OrbitControls, Environment } from '@react-three/drei';
import './App.css';

import { PCViewer3D } from './components/PCViewer3D';
import { useAssemblyStore } from './store/assemblyStore';
import type { AssemblyStep, RgbMode } from './store/assemblyStore';
import { validatePCBuild } from './engine/compatibility';
import { audioEngine } from './engine/audio';
import type { PCBuild, CPU, Motherboard, GPU, PSU, Case } from './types/hardware';

import cpusData from './data/cpus.json';
import motherboardsData from './data/motherboards.json';
import gpusData from './data/gpus.json';
import psusData from './data/psus.json';
import casesData from './data/cases.json';

const cpus: CPU[] = cpusData as CPU[];
const motherboards: Motherboard[] = motherboardsData as Motherboard[];
const gpus: GPU[] = gpusData as GPU[];
const psus: PSU[] = psusData as PSU[];
const cases: Case[] = casesData as Case[];

function App() {
  const {
    currentStep,
    inventory,
    rgbMode,
    rgbColor,
    isPoweredOn,
    setStep,
    selectPart,
    setRgbMode,
    setRgbColor,
    togglePower,
    resetBuild
  } = useAssemblyStore();

  useEffect(() => {
    audioEngine.init();

    const handleInteraction = () => {
      audioEngine.init();
      document.removeEventListener('click', handleInteraction);
    };
    document.addEventListener('click', handleInteraction);
    return () => document.removeEventListener('click', handleInteraction);
  }, []);

  const build: PCBuild = useMemo(() => {
    return {
      cpu: cpus.find(c => c.id === inventory.cpuId),
      motherboard: motherboards.find(m => m.id === inventory.motherboardId),
      gpu: gpus.find(g => g.id === inventory.gpuId),
      psu: psus.find(p => p.id === inventory.psuId),
      case: cases.find(c => c.id === inventory.caseId),
    };
  }, [inventory]);

  const validation = useMemo(() => validatePCBuild(build), [build]);

  const totalCost = (build.cpu?.price || 0) +
                    (build.motherboard?.price || 0) +
                    (build.gpu?.price || 0) +
                    (build.psu?.price || 0) +
                    (build.case?.price || 0);

  const stepLabels: Record<AssemblyStep, string> = {
    SELECT_CASE: "Select a Case",
    INSTALL_MOTHERBOARD: "Select & Install Motherboard",
    INSTALL_CPU: "Select & Install CPU",
    APPLY_THERMAL_PASTE: "Apply Thermal Paste",
    INSTALL_COOLER: "Install CPU Cooler",
    INSTALL_RAM: "Install RAM",
    INSTALL_GPU: "Select & Install GPU",
    INSTALL_PSU: "Select & Install PSU",
    BOOT_OS: "Power On System",
  };

  return (
    <div className="h-screen w-full bg-slate-950 text-slate-100 flex flex-col font-sans overflow-hidden">
      {/* Top Bar */}
      <header className="h-16 bg-slate-900 border-b border-slate-800 flex justify-between items-center px-6 z-10 shrink-0 shadow-lg">
        <div>
          <h1 className="text-xl font-bold text-emerald-400">PC Tycoon 2 Workbench</h1>
        </div>
        <div className="flex space-x-6">
          <div className="text-sm">
            <span className="text-slate-400 block">Total Cost</span>
            <span className="font-semibold">${totalCost.toFixed(2)}</span>
          </div>
          <div className="text-sm">
            <span className="text-slate-400 block">TDP / PSU</span>
            <span className="font-semibold text-yellow-400">{validation.totalTdp}W / {validation.recommendedPsuWattage}W</span>
          </div>
          <button
            onClick={resetBuild}
            className="px-3 py-1 bg-red-900/50 hover:bg-red-900 border border-red-500 rounded text-sm transition-colors"
          >
            Reset
          </button>
        </div>
      </header>

      {/* Main Content Area */}
      <div className="flex-1 relative">
        {/* 3D Canvas */}
        <div className="absolute inset-0 bg-gradient-to-b from-slate-900 to-slate-950">
          <Canvas camera={{ position: [5, 2, 8], fov: 50 }} shadows>
            <OrbitControls
              enablePan={false}
              minPolarAngle={Math.PI / 4}
              maxPolarAngle={Math.PI / 2}
              minDistance={3}
              maxDistance={12}
            />
            <Environment preset="studio" />
            <PCViewer3D />
          </Canvas>
        </div>

        {/* Overlay HUD - Current Step & Warnings */}
        <div className="absolute top-4 left-1/2 -translate-x-1/2 text-center pointer-events-none z-10">
          <div className="bg-slate-800/80 backdrop-blur-md px-6 py-3 rounded-full border border-slate-700 shadow-xl inline-block">
            <h2 className="text-lg font-bold text-white tracking-wide">
              Step: {stepLabels[currentStep]}
            </h2>
            <p className="text-sm text-slate-300">Click the glowing hotspot to assemble</p>
          </div>

          {validation.errors.length > 0 && (
            <div className="mt-4 p-3 bg-red-900/80 backdrop-blur-md border border-red-500 rounded-lg shadow-xl text-left pointer-events-auto max-w-md mx-auto">
              <ul className="list-disc pl-5 space-y-1">
                {validation.errors.map((error, idx) => (
                  <li key={idx} className="text-red-200 text-sm">{error}</li>
                ))}
              </ul>
            </div>
          )}
        </div>

        {/* OS / RGB Control Panel */}
        {isPoweredOn && (
          <div className="absolute top-24 right-6 bg-slate-900/90 backdrop-blur-md border border-emerald-500/50 p-4 rounded-lg shadow-2xl w-64 z-20 transition-all">
            <h3 className="text-md font-bold text-emerald-400 mb-3 border-b border-slate-700 pb-2">Lighting Software</h3>
            <div className="space-y-4">
              <div>
                <label className="block text-xs text-slate-400 mb-1">Mode</label>
                <select
                  className="w-full bg-slate-950 border border-slate-700 rounded p-1 text-sm text-slate-200"
                  value={rgbMode}
                  onChange={(e) => setRgbMode(e.target.value as RgbMode)}
                >
                  <option value="Static">Static</option>
                  <option value="Breathing">Breathing</option>
                  <option value="Rainbow Cycle">Rainbow Cycle</option>
                </select>
              </div>
              {rgbMode !== 'Rainbow Cycle' && (
                <div>
                  <label className="block text-xs text-slate-400 mb-1">Color</label>
                  <input
                    type="color"
                    className="w-full h-8 rounded bg-transparent cursor-pointer"
                    value={rgbColor}
                    onChange={(e) => setRgbColor(e.target.value)}
                  />
                </div>
              )}
              <button
                onClick={() => {
                  togglePower();
                  audioEngine.stopFan();
                }}
                className="w-full py-1.5 mt-2 bg-red-600/80 hover:bg-red-600 rounded text-sm text-white transition-colors"
              >
                Power Off
              </button>
            </div>
          </div>
        )}
      </div>

      {/* Bottom Inventory Tray */}
      <div className="h-48 bg-slate-900 border-t border-slate-800 p-4 shrink-0 shadow-[0_-10px_20px_rgba(0,0,0,0.3)] z-20">
        <div className="max-w-6xl mx-auto h-full flex flex-col">
          <h3 className="text-sm font-semibold text-slate-400 mb-2 uppercase tracking-wider">Inventory</h3>

          <div className="flex-1 overflow-x-auto">
            {currentStep === 'SELECT_CASE' && (
               <div className="flex space-x-4 pb-2">
                 {cases.map(c => (
                   <button
                     key={c.id}
                     onClick={() => { selectPart('caseId', c.id); setStep('INSTALL_MOTHERBOARD'); }}
                     className={`min-w-48 p-3 rounded border text-left transition-all ${inventory.caseId === c.id ? 'bg-slate-700 border-emerald-500' : 'bg-slate-800 border-slate-700 hover:border-slate-500'}`}
                   >
                     <div className="font-semibold text-sm truncate">{c.name}</div>
                     <div className="text-xs text-slate-400">${c.price} | Max GPU: {c.maxGpuLength}mm</div>
                   </button>
                 ))}
               </div>
            )}

            {currentStep === 'INSTALL_MOTHERBOARD' && (
               <div className="flex space-x-4 pb-2">
                 {motherboards.map(mb => (
                   <button
                     key={mb.id}
                     onClick={() => selectPart('motherboardId', mb.id)}
                     className={`min-w-48 p-3 rounded border text-left transition-all ${inventory.motherboardId === mb.id ? 'bg-slate-700 border-emerald-500' : 'bg-slate-800 border-slate-700 hover:border-slate-500'}`}
                   >
                     <div className="font-semibold text-sm truncate">{mb.name}</div>
                     <div className="text-xs text-slate-400">${mb.price} | {mb.socket}</div>
                   </button>
                 ))}
               </div>
            )}

            {currentStep === 'INSTALL_CPU' && (
               <div className="flex space-x-4 pb-2">
                 {cpus.map(cpu => (
                   <button
                     key={cpu.id}
                     onClick={() => selectPart('cpuId', cpu.id)}
                     className={`min-w-48 p-3 rounded border text-left transition-all ${inventory.cpuId === cpu.id ? 'bg-slate-700 border-emerald-500' : 'bg-slate-800 border-slate-700 hover:border-slate-500'}`}
                   >
                     <div className="font-semibold text-sm truncate">{cpu.name}</div>
                     <div className="text-xs text-slate-400">${cpu.price} | {cpu.socket}</div>
                   </button>
                 ))}
               </div>
            )}

            {currentStep === 'INSTALL_GPU' && (
               <div className="flex space-x-4 pb-2">
                 {gpus.map(gpu => (
                   <button
                     key={gpu.id}
                     onClick={() => selectPart('gpuId', gpu.id)}
                     className={`min-w-48 p-3 rounded border text-left transition-all ${inventory.gpuId === gpu.id ? 'bg-slate-700 border-emerald-500' : 'bg-slate-800 border-slate-700 hover:border-slate-500'}`}
                   >
                     <div className="font-semibold text-sm truncate">{gpu.name}</div>
                     <div className="text-xs text-slate-400">${gpu.price} | {gpu.lengthMm}mm</div>
                   </button>
                 ))}
               </div>
            )}

            {currentStep === 'INSTALL_PSU' && (
               <div className="flex space-x-4 pb-2">
                 {psus.map(psu => (
                   <button
                     key={psu.id}
                     onClick={() => selectPart('psuId', psu.id)}
                     className={`min-w-48 p-3 rounded border text-left transition-all ${inventory.psuId === psu.id ? 'bg-slate-700 border-emerald-500' : 'bg-slate-800 border-slate-700 hover:border-slate-500'}`}
                   >
                     <div className="font-semibold text-sm truncate">{psu.name}</div>
                     <div className="text-xs text-slate-400">${psu.price} | {psu.wattage}W</div>
                   </button>
                 ))}
               </div>
            )}

            {(currentStep === 'APPLY_THERMAL_PASTE' || currentStep === 'INSTALL_COOLER' || currentStep === 'INSTALL_RAM' || currentStep === 'BOOT_OS') && (
              <div className="flex items-center justify-center h-full text-slate-500 italic text-sm">
                No inventory selection required for this step. Interact with the 3D viewer.
              </div>
            )}
          </div>
        </div>
      </div>
    </div>
  );
}

export default App;
