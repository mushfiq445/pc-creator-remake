import { useState, useMemo } from 'react';
import './App.css';

import { validatePCBuild } from './engine/compatibility';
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
  const [selectedCpuId, setSelectedCpuId] = useState<string>('');
  const [selectedMotherboardId, setSelectedMotherboardId] = useState<string>('');
  const [selectedGpuId, setSelectedGpuId] = useState<string>('');
  const [selectedPsuId, setSelectedPsuId] = useState<string>('');
  const [selectedCaseId, setSelectedCaseId] = useState<string>('');

  const build: PCBuild = useMemo(() => {
    return {
      cpu: cpus.find(c => c.id === selectedCpuId),
      motherboard: motherboards.find(m => m.id === selectedMotherboardId),
      gpu: gpus.find(g => g.id === selectedGpuId),
      psu: psus.find(p => p.id === selectedPsuId),
      case: cases.find(c => c.id === selectedCaseId),
    };
  }, [selectedCpuId, selectedMotherboardId, selectedGpuId, selectedPsuId, selectedCaseId]);

  const validation = useMemo(() => validatePCBuild(build), [build]);

  const totalCost = (build.cpu?.price || 0) +
                    (build.motherboard?.price || 0) +
                    (build.gpu?.price || 0) +
                    (build.psu?.price || 0) +
                    (build.case?.price || 0);

  const handleClearBuild = () => {
    setSelectedCpuId('');
    setSelectedMotherboardId('');
    setSelectedGpuId('');
    setSelectedPsuId('');
    setSelectedCaseId('');
  };

  return (
    <div className="min-h-screen bg-slate-900 text-slate-100 p-8 font-sans">
      <div className="max-w-4xl mx-auto">
        <header className="mb-8 flex justify-between items-center pb-4 border-b border-slate-700">
          <div>
            <h1 className="text-3xl font-bold text-emerald-400">PC Tycoon Workbench</h1>
            <p className="text-slate-400">Design your dream rig</p>
          </div>
          <div className="text-right">
            <div className="text-xl font-semibold">Budget Used: ${totalCost.toFixed(2)}</div>
            <div className="text-sm text-slate-400">Total TDP: {validation.totalTdp}W</div>
          </div>
        </header>

        {validation.errors.length > 0 && (
          <div className="mb-6 p-4 bg-red-900/50 border border-red-500 rounded-lg">
            <h2 className="text-lg font-semibold text-red-400 mb-2">Compatibility Issues:</h2>
            <ul className="list-disc pl-5 space-y-1">
              {validation.errors.map((error, idx) => (
                <li key={idx} className="text-red-200">{error}</li>
              ))}
            </ul>
          </div>
        )}

        <div className="grid grid-cols-1 md:grid-cols-3 gap-8">
          <div className="md:col-span-2 space-y-6">

            {/* CPU Selection */}
            <div className="bg-slate-800 p-6 rounded-lg border border-slate-700 shadow-lg">
              <label className="block text-sm font-medium text-slate-300 mb-2">CPU</label>
              <select
                className="w-full bg-slate-950 border border-slate-600 rounded p-2 text-slate-200 focus:outline-none focus:border-emerald-500"
                value={selectedCpuId}
                onChange={(e) => setSelectedCpuId(e.target.value)}
              >
                <option value="">-- Select CPU --</option>
                {cpus.map(cpu => (
                  <option key={cpu.id} value={cpu.id}>
                    {cpu.name} - ${cpu.price} ({cpu.socket})
                  </option>
                ))}
              </select>
            </div>

            {/* Motherboard Selection */}
            <div className="bg-slate-800 p-6 rounded-lg border border-slate-700 shadow-lg">
              <label className="block text-sm font-medium text-slate-300 mb-2">Motherboard</label>
              <select
                className="w-full bg-slate-950 border border-slate-600 rounded p-2 text-slate-200 focus:outline-none focus:border-emerald-500"
                value={selectedMotherboardId}
                onChange={(e) => setSelectedMotherboardId(e.target.value)}
              >
                <option value="">-- Select Motherboard --</option>
                {motherboards.map(mb => (
                  <option key={mb.id} value={mb.id}>
                    {mb.name} - ${mb.price} ({mb.socket}, {mb.formFactor})
                  </option>
                ))}
              </select>
            </div>

            {/* GPU Selection */}
            <div className="bg-slate-800 p-6 rounded-lg border border-slate-700 shadow-lg">
              <label className="block text-sm font-medium text-slate-300 mb-2">GPU</label>
              <select
                className="w-full bg-slate-950 border border-slate-600 rounded p-2 text-slate-200 focus:outline-none focus:border-emerald-500"
                value={selectedGpuId}
                onChange={(e) => setSelectedGpuId(e.target.value)}
              >
                <option value="">-- Select GPU --</option>
                {gpus.map(gpu => (
                  <option key={gpu.id} value={gpu.id}>
                    {gpu.name} - ${gpu.price} ({gpu.lengthMm}mm)
                  </option>
                ))}
              </select>
            </div>

            {/* PSU Selection */}
            <div className="bg-slate-800 p-6 rounded-lg border border-slate-700 shadow-lg">
              <label className="block text-sm font-medium text-slate-300 mb-2">Power Supply (PSU)</label>
              <select
                className="w-full bg-slate-950 border border-slate-600 rounded p-2 text-slate-200 focus:outline-none focus:border-emerald-500"
                value={selectedPsuId}
                onChange={(e) => setSelectedPsuId(e.target.value)}
              >
                <option value="">-- Select PSU --</option>
                {psus.map(psu => (
                  <option key={psu.id} value={psu.id}>
                    {psu.name} - ${psu.price} ({psu.wattage}W)
                  </option>
                ))}
              </select>
              {validation.recommendedPsuWattage > 50 && (
                <p className="mt-2 text-sm text-yellow-500">
                  Recommended Wattage: {validation.recommendedPsuWattage}W
                </p>
              )}
            </div>

            {/* Case Selection */}
            <div className="bg-slate-800 p-6 rounded-lg border border-slate-700 shadow-lg">
              <label className="block text-sm font-medium text-slate-300 mb-2">Case</label>
              <select
                className="w-full bg-slate-950 border border-slate-600 rounded p-2 text-slate-200 focus:outline-none focus:border-emerald-500"
                value={selectedCaseId}
                onChange={(e) => setSelectedCaseId(e.target.value)}
              >
                <option value="">-- Select Case --</option>
                {cases.map(c => (
                  <option key={c.id} value={c.id}>
                    {c.name} - ${c.price} (Max GPU: {c.maxGpuLength}mm)
                  </option>
                ))}
              </select>
            </div>

          </div>

          {/* Sidebar Summary */}
          <div className="md:col-span-1">
            <div className="bg-slate-800 p-6 rounded-lg border border-slate-700 shadow-lg sticky top-8">
              <h2 className="text-xl font-bold text-white mb-4">Build Summary</h2>

              <div className="space-y-3 mb-6">
                <div className="flex justify-between">
                  <span className="text-slate-400">Status</span>
                  {validation.isValid ? (
                    <span className="text-emerald-400 font-semibold">Valid</span>
                  ) : (
                    <span className="text-red-400 font-semibold">Invalid</span>
                  )}
                </div>
                <div className="flex justify-between">
                  <span className="text-slate-400">Total Cost</span>
                  <span className="text-white">${totalCost.toFixed(2)}</span>
                </div>
                <div className="flex justify-between">
                  <span className="text-slate-400">Total TDP</span>
                  <span className="text-white">{validation.totalTdp}W</span>
                </div>
                <div className="flex justify-between">
                  <span className="text-slate-400">Recommended PSU</span>
                  <span className="text-yellow-400">{validation.recommendedPsuWattage}W</span>
                </div>
              </div>

              <button
                onClick={handleClearBuild}
                className="w-full py-2 px-4 bg-slate-700 hover:bg-slate-600 text-white rounded transition-colors"
              >
                Clear Build
              </button>
            </div>
          </div>
        </div>
      </div>
    </div>
  );
}

export default App;
