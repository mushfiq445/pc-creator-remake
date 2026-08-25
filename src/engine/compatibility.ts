import type { PCBuild, ValidationResult } from '../types/hardware';

export function validatePCBuild(build: PCBuild): ValidationResult {
  const errors: string[] = [];
  let totalTdp = 0;

  if (build.cpu) totalTdp += build.cpu.tdp;
  if (build.gpu) totalTdp += build.gpu.tdp;
  totalTdp += 50;

  if (build.cpu && build.motherboard) {
    if (build.cpu.socket !== build.motherboard.socket) {
      errors.push(`Socket mismatch: CPU socket (${build.cpu.socket}) is incompatible with Motherboard (${build.motherboard.socket}).`);
    }
  }

  if (build.case && build.motherboard) {
    if (!build.case.supportedFormFactors.includes(build.motherboard.formFactor)) {
      errors.push(`Form factor mismatch: Case does not fit ${build.motherboard.formFactor} motherboard.`);
    }
  }

  if (build.case && build.gpu) {
    if (build.gpu.lengthMm > build.case.maxGpuLength) {
      errors.push(`GPU clearance error: GPU (${build.gpu.lengthMm}mm) exceeds case limit (${build.case.maxGpuLength}mm).`);
    }
  }

  const recommendedPsuWattage = Math.ceil((totalTdp * 1.25) / 50) * 50;
  if (build.psu) {
    if (build.psu.wattage < totalTdp) {
      errors.push(`Insufficient PSU wattage: Total load is ${totalTdp}W, but PSU is ${build.psu.wattage}W.`);
    }
  }

  return {
    isValid: errors.length === 0,
    errors,
    totalTdp,
    recommendedPsuWattage,
  };
}
