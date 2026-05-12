// --- Scroll Reveal Animations ---
document.addEventListener('DOMContentLoaded', () => {
    const observerOptions = {
        root: null,
        rootMargin: '0px 0px -15% 0px',
        threshold: 0.1
    };

    const observer = new IntersectionObserver((entries) => {
        entries.forEach(entry => {
            if (entry.isIntersecting) {
                entry.target.classList.add('is-visible');
                observer.unobserve(entry.target);
            }
        });
    }, observerOptions);

    const animatedElements = document.querySelectorAll('.animate-fade-up, .animate-fade-in, .animate-scale-up, .animate-slide-up, .animate-slide-left, .animate-slide-right');
    animatedElements.forEach(el => observer.observe(el));

    const navbar = document.getElementById('navbar');
    window.addEventListener('scroll', () => {
        if (window.scrollY > 50) {
            navbar.classList.add('scrolled');
        } else {
            navbar.classList.remove('scrolled');
        }
    }, { passive: true });

    // --- Visualisation Showcase Logic ---
    const visContent = document.querySelectorAll('.vis-content-wrapper');
    const dockItems = document.querySelectorAll('.dock-item');
    let currentIndex = 0;
    const intervalTime = 5000; // 5 seconds per item
    let visTimer;
    let startTime;

    function showVis(index) {
        // Remove active class from all
        visContent.forEach(el => el.classList.remove('active'));
        dockItems.forEach(el => el.classList.remove('active'));
        
        // Reset progress bars
        document.querySelectorAll('.dock-progress').forEach(p => {
            p.style.transition = 'none';
            p.style.width = '0%';
        });

        // Activate new
        visContent[index].classList.add('active');
        dockItems[index].classList.add('active');
        
        // Start progress bar animation
        const activeProgress = dockItems[index].querySelector('.dock-progress');
        setTimeout(() => {
            activeProgress.style.transition = `width ${intervalTime}ms linear`;
            activeProgress.style.width = '100%';
        }, 10);

        currentIndex = index;
        startTime = Date.now();
        
        // Clear and restart timer
        clearTimeout(visTimer);
        visTimer = setTimeout(nextVis, intervalTime);
    }

    function nextVis() {
        let nextIndex = (currentIndex + 1) % visContent.length;
        showVis(nextIndex);
    }

    // Dock Click Handlers
    dockItems.forEach((item, idx) => {
        item.addEventListener('click', () => {
            showVis(idx);
        });
    });

    // Start the showcase
    showVis(0);
});

// --- Generic Copy to Clipboard ---
function copyCmd(btn) {
    const wrapper = btn.closest('.install-command');
    const cmd = wrapper.getAttribute('data-cmd') || wrapper.querySelector('code').textContent;
    navigator.clipboard.writeText(cmd).then(() => {
        btn.classList.add('copied');
        btn.innerHTML = '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="20 6 9 17 4 12"></polyline></svg>';
        setTimeout(() => {
            btn.classList.remove('copied');
            btn.innerHTML = '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="9" y="9" width="13" height="13" rx="2" ry="2"></rect><path d="M5 15H4a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2h9a2 2 0 0 1 2 2v1"></path></svg>';
        }, 2000);
    });
}
