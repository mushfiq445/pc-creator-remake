import { describe, it, expect } from 'vitest';
import { validatePCBuild } from '../engine/compatibility';
import type { PCBuild, CPU, Motherboard, GPU, PSU, Case } from '../types/hardware';

describe('PC Compatibility Engine', () => {
  const mockCPU: CPU = { id: 'c1', name: 'CPU 1', socket: 'AM5', baseClock: 4.7, tdp: 105, price: 200, benchmarkScore: 20000 };
  const mockMotherboard: Motherboard = { id: 'm1', name: 'MB 1', socket: 'AM5', ramType: 'DDR5', formFactor: 'ATX', maxRamSlots: 4, price: 150 };
  const mockGPU: GPU = { id: 'g1', name: 'GPU 1', vram: 12, lengthMm: 300, tdp: 250, price: 400, benchmarkScore: 15000 };
  const mockPSU: PSU = { id: 'p1', name: 'PSU 1', wattage: 750, price: 100 };
  const mockCase: Case = { id: 'ca1', name: 'Case 1', supportedFormFactors: ['ATX', 'Micro-ATX'], maxGpuLength: 350, price: 80 };

  it('should validate a correct full build', () => {
    const build: PCBuild = { cpu: mockCPU, motherboard: mockMotherboard, gpu: mockGPU, psu: mockPSU, case: mockCase };
    const result = validatePCBuild(build);
    expect(result.isValid).toBe(true);
    expect(result.errors.length).toBe(0);
    expect(result.totalTdp).toBe(105 + 250 + 50); // cpu + gpu + 50 base
  });

  it('should invalidate when socket mismatches', () => {
    const invalidCPU = { ...mockCPU, socket: 'LGA1700' as const };
    const build: PCBuild = { cpu: invalidCPU, motherboard: mockMotherboard };
    const result = validatePCBuild(build);
    expect(result.isValid).toBe(false);
    expect(result.errors).toContain('Socket mismatch: CPU socket (LGA1700) is incompatible with Motherboard (AM5).');
  });

  it('should invalidate when form factor mismatches', () => {
    const smallCase = { ...mockCase, supportedFormFactors: ['Mini-ITX' as const] };
    const build: PCBuild = { motherboard: mockMotherboard, case: smallCase };
    const result = validatePCBuild(build);
    expect(result.isValid).toBe(false);
    expect(result.errors).toContain('Form factor mismatch: Case does not fit ATX motherboard.');
  });

  it('should invalidate when GPU exceeds case max length', () => {
    const bigGPU = { ...mockGPU, lengthMm: 400 };
    const build: PCBuild = { gpu: bigGPU, case: mockCase };
    const result = validatePCBuild(build);
    expect(result.isValid).toBe(false);
    expect(result.errors).toContain('GPU clearance error: GPU (400mm) exceeds case limit (350mm).');
  });

  it('should invalidate when PSU wattage is insufficient', () => {
    const smallPSU = { ...mockPSU, wattage: 300 };
    const build: PCBuild = { cpu: mockCPU, gpu: mockGPU, psu: smallPSU };
    const result = validatePCBuild(build);
    expect(result.isValid).toBe(false);
    expect(result.errors).toContain(`Insufficient PSU wattage: Total load is 405W, but PSU is 300W.`);
  });
});
