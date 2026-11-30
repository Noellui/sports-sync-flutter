let razorpayScript;

function loadCheckout() {
  if (window.Razorpay) return Promise.resolve();
  if (!razorpayScript) {
    razorpayScript = new Promise((resolve, reject) => {
      const script = document.createElement('script');
      script.src = 'https://checkout.razorpay.com/v1/checkout.js';
      script.onload = () => window.Razorpay ? resolve() : reject(new Error('Checkout unavailable'));
      script.onerror = () => reject(new Error('Could not load Razorpay. Check your connection and retry.'));
      document.head.appendChild(script);
    }).catch(error => {
      razorpayScript = undefined;
      throw error;
    });
  }
  return razorpayScript;
}

window.sportsSyncCheckout = async options => {
  await loadCheckout();
  return new Promise((resolve, reject) => {
    const checkout = new window.Razorpay({
      ...options,
      handler: resolve,
      retry: { enabled: false },
      modal: { ondismiss: () => reject(new Error('Checkout closed. You can retry while your slot is held.')) },
    });
    checkout.on('payment.failed', response => {
      reject(new Error(response.error?.description || 'Payment failed. Please try again.'));
      checkout.close();
    });
    checkout.open();
  });
};
