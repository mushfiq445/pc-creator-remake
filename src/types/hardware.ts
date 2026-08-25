export type SocketType = 'AM4' | 'AM5' | 'LGA1700' | 'LGA1200';
export type RamType = 'DDR4' | 'DDR5';
export type FormFactor = 'ATX' | 'Micro-ATX' | 'Mini-ITX';

export interface CPU {
  id: string;
  name: string;
  socket: SocketType;
  baseClock: number;
  tdp: number;
  price: number;
  benchmarkScore: number;
}

export interface Motherboard {
  id: string;
  name: string;
  socket: SocketType;
  ramType: RamType;
  formFactor: FormFactor;
  maxRamSlots: number;
  price: number;
}

export interface GPU {
  id: string;
  name: string;
  vram: number;
  lengthMm: number;
  tdp: number;
  price: number;
  benchmarkScore: number;
}

export interface PSU {
  id: string;
  name: string;
  wattage: number;
  price: number;
}

export interface Case {
  id: string;
  name: string;
  supportedFormFactors: FormFactor[];
  maxGpuLength: number;
  price: number;
}

export interface PCBuild {
  case?: Case;
  motherboard?: Motherboard;
  cpu?: CPU;
  gpu?: GPU;
  psu?: PSU;
}

export interface ValidationResult {
  isValid: boolean;
  errors: string[];
  totalTdp: number;
  recommendedPsuWattage: number;
}
