import { create } from 'zustand';

export type AssemblyStep =
  | 'SELECT_CASE'
  | 'INSTALL_MOTHERBOARD'
  | 'INSTALL_CPU'
  | 'APPLY_THERMAL_PASTE'
  | 'INSTALL_COOLER'
  | 'INSTALL_RAM'
  | 'INSTALL_GPU'
  | 'INSTALL_PSU'
  | 'BOOT_OS';

export type RgbMode = 'Static' | 'Breathing' | 'Rainbow Cycle';

export interface InventorySelection {
  caseId: string | null;
  motherboardId: string | null;
  cpuId: string | null;
  gpuId: string | null;
  psuId: string | null;
  ramId: string | null; // Just treating RAM as generic for visual purposes here
}

export interface AssemblyState {
  currentStep: AssemblyStep;
  inventory: InventorySelection;
  rgbMode: RgbMode;
  rgbColor: string;
  isPoweredOn: boolean;

  setStep: (step: AssemblyStep) => void;
  advanceStep: () => void;
  selectPart: (category: keyof InventorySelection, id: string) => void;
  setRgbMode: (mode: RgbMode) => void;
  setRgbColor: (color: string) => void;
  togglePower: () => void;
  resetBuild: () => void;
}

const stepsOrder: AssemblyStep[] = [
  'SELECT_CASE',
  'INSTALL_MOTHERBOARD',
  'INSTALL_CPU',
  'APPLY_THERMAL_PASTE',
  'INSTALL_COOLER',
  'INSTALL_RAM',
  'INSTALL_GPU',
  'INSTALL_PSU',
  'BOOT_OS'
];

export const useAssemblyStore = create<AssemblyState>((set, get) => ({
  currentStep: 'SELECT_CASE',
  inventory: {
    caseId: null,
    motherboardId: null,
    cpuId: null,
    gpuId: null,
    psuId: null,
    ramId: null,
  },
  rgbMode: 'Rainbow Cycle',
  rgbColor: '#00ffff', // cyan default
  isPoweredOn: false,

  setStep: (step) => set({ currentStep: step }),

  advanceStep: () => {
    const { currentStep } = get();
    const currentIndex = stepsOrder.indexOf(currentStep);
    if (currentIndex < stepsOrder.length - 1) {
      set({ currentStep: stepsOrder[currentIndex + 1] });
    }
  },

  selectPart: (category, id) => set((state) => ({
    inventory: {
      ...state.inventory,
      [category]: id
    }
  })),

  setRgbMode: (mode) => set({ rgbMode: mode }),
  setRgbColor: (color) => set({ rgbColor: color }),

  togglePower: () => set((state) => ({ isPoweredOn: !state.isPoweredOn })),

  resetBuild: () => set({
    currentStep: 'SELECT_CASE',
    inventory: {
      caseId: null,
      motherboardId: null,
      cpuId: null,
      gpuId: null,
      psuId: null,
      ramId: null,
    },
    isPoweredOn: false,
  }),
}));
