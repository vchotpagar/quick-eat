// रिअल-टाइम प्रोडक्शन बग्स (Chaos) सिम्युलेट करण्यासाठी स्विचेस
const chaosFlags = {
  paymentTimeout: false,   // true केल्यास 504 Payment Gateway Timeout येईल
  webhookFail: false,      // true केल्यास पैसे कट होतील पण ऑर्डर Pending राहील
  dbSlow: false,           // true केल्यास DB क्वेरी 4 सेकंद स्लो होईल
  unhealthy: false,        // true केल्यास /ready फेल होईल (502/Unhealthy)
  memoryLeak: false        // true केल्यास मेमरी वाढून OOMKilled होईल
};

let leakedMemory = [];

function triggerMemoryLeak() {
  // प्रत्येक कॉलवर ~5MB मेमरी अडकवते
  leakedMemory.push(Buffer.alloc(5 * 1024 * 1024, 'x'));
  return leakedMemory.length * 5;
}

function resetChaos() {
  chaosFlags.paymentTimeout = false;
  chaosFlags.webhookFail = false;
  chaosFlags.dbSlow = false;
  chaosFlags.unhealthy = false;
  chaosFlags.memoryLeak = false;
  leakedMemory = [];
}

module.exports = { chaosFlags, triggerMemoryLeak, resetChaos };