class AudioManager {
  context: AudioContext | null = null;
  fanOscillator: OscillatorNode | null = null;
  fanGain: GainNode | null = null;

  init() {
    if (!this.context) {
      this.context = new (window.AudioContext || (window as any).webkitAudioContext)();
    }
    if (this.context.state === 'suspended') {
      this.context.resume();
    }
  }

  playClick() {
    if (!this.context) return;
    const osc = this.context.createOscillator();
    const gainNode = this.context.createGain();

    osc.type = 'triangle';
    osc.frequency.setValueAtTime(800, this.context.currentTime);
    osc.frequency.exponentialRampToValueAtTime(100, this.context.currentTime + 0.05);

    gainNode.gain.setValueAtTime(0.5, this.context.currentTime);
    gainNode.gain.exponentialRampToValueAtTime(0.01, this.context.currentTime + 0.05);

    osc.connect(gainNode);
    gainNode.connect(this.context.destination);

    osc.start();
    osc.stop(this.context.currentTime + 0.05);
  }

  playScrew() {
    if (!this.context) return;

    // Simulate screw driving with modulated noise
    const bufferSize = this.context.sampleRate * 0.2; // 0.2 seconds
    const buffer = this.context.createBuffer(1, bufferSize, this.context.sampleRate);
    const data = buffer.getChannelData(0);
    for (let i = 0; i < bufferSize; i++) {
      data[i] = Math.random() * 2 - 1;
    }

    const noiseSource = this.context.createBufferSource();
    noiseSource.buffer = buffer;

    // Filter to make it sound mechanical
    const filter = this.context.createBiquadFilter();
    filter.type = 'bandpass';
    filter.frequency.value = 1200;
    filter.Q.value = 2;

    const gainNode = this.context.createGain();
    gainNode.gain.setValueAtTime(0.5, this.context.currentTime);
    gainNode.gain.linearRampToValueAtTime(0.1, this.context.currentTime + 0.15);
    gainNode.gain.linearRampToValueAtTime(0, this.context.currentTime + 0.2);

    noiseSource.connect(filter);
    filter.connect(gainNode);
    gainNode.connect(this.context.destination);

    noiseSource.start();
  }

  playBiosBeep() {
    if (!this.context) return;
    const osc = this.context.createOscillator();
    const gainNode = this.context.createGain();

    osc.type = 'square';
    osc.frequency.setValueAtTime(800, this.context.currentTime);

    gainNode.gain.setValueAtTime(0.1, this.context.currentTime);
    gainNode.gain.setValueAtTime(0.1, this.context.currentTime + 0.1);
    gainNode.gain.linearRampToValueAtTime(0, this.context.currentTime + 0.15);

    osc.connect(gainNode);
    gainNode.connect(this.context.destination);

    osc.start();
    osc.stop(this.context.currentTime + 0.15);
  }

  startFan() {
    if (!this.context || this.fanOscillator) return;

    // Create a low frequency noise/rumble for fans
    const bufferSize = this.context.sampleRate * 2; // 2 seconds loop
    const buffer = this.context.createBuffer(1, bufferSize, this.context.sampleRate);
    const data = buffer.getChannelData(0);
    for (let i = 0; i < bufferSize; i++) {
      data[i] = Math.random() * 2 - 1;
    }

    const noiseSource = this.context.createBufferSource();
    noiseSource.buffer = buffer;
    noiseSource.loop = true;

    const filter = this.context.createBiquadFilter();
    filter.type = 'lowpass';
    filter.frequency.value = 400;

    this.fanGain = this.context.createGain();
    this.fanGain.gain.setValueAtTime(0.01, this.context.currentTime);
    this.fanGain.gain.linearRampToValueAtTime(0.1, this.context.currentTime + 1.0); // spin up

    noiseSource.connect(filter);
    filter.connect(this.fanGain);
    this.fanGain.connect(this.context.destination);

    noiseSource.start();

    // Keeping track of nodes to stop later (we technically need to store source to stop)
    (this as any)._fanSource = noiseSource;
    this.fanOscillator = noiseSource as unknown as OscillatorNode; // using variable for tracking state
  }

  stopFan() {
    if (!this.context || !this.fanGain || !(this as any)._fanSource) return;

    this.fanGain.gain.linearRampToValueAtTime(0, this.context.currentTime + 1.0); // spin down
    const source = (this as any)._fanSource as AudioBufferSourceNode;
    source.stop(this.context.currentTime + 1.0);

    setTimeout(() => {
      this.fanOscillator = null;
      this.fanGain = null;
      (this as any)._fanSource = null;
    }, 1000);
  }
}

export const audioEngine = new AudioManager();
