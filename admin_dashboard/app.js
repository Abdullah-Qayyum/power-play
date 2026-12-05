// Firebase Configuration (from firebase_options.dart)
const firebaseConfig = {
    apiKey: 'AIzaSyCvjZ_NgzP9PXLd5KzQr0eS8bBlQ_DdhVk',
    appId: '1:867123634846:web:a82929c9ca9f835219918f',
    messagingSenderId: '867123634846',
    projectId: 'power-play-808ec',
    authDomain: 'power-play-808ec.firebaseapp.com',
    storageBucket: 'power-play-808ec.firebasestorage.app',
    measurementId: 'G-NWYGN4DEFP',
};

// Initialize Firebase
firebase.initializeApp(firebaseConfig);
const db = firebase.firestore();
const auth = firebase.auth();

// DOM Elements
const requestList = document.getElementById('requestList');
const loading = document.getElementById('loading');
const noRequests = document.getElementById('noRequests');
const reviewModal = document.getElementById('reviewModal');
const closeModal = document.getElementById('closeModal');
const adminEmail = document.getElementById('adminEmail');
const logoutBtn = document.getElementById('logoutBtn');

// Modal Elements
const modalVenueName = document.getElementById('modalVenueName');
const docBusiness = document.getElementById('docBusiness');
const docCnic = document.getElementById('docCnic');
const docBill = document.getElementById('docBill');
const adminNotes = document.getElementById('adminNotes');
const approveBtn = document.getElementById('approveBtn');
const rejectBtn = document.getElementById('rejectBtn');

let currentVenueId = null;

// Auth State Listener
auth.onAuthStateChanged(user => {
    if (user) {
        adminEmail.innerText = user.email;
        fetchRequests();
    } else {
        // Simple mock login for demonstration purposes
        // In a real app, this would redirect to a login page
        console.log("No user signed in. Using guest mode for demo.");
        fetchRequests(); 
    }
});

// Fetch Pending Requests
function fetchRequests() {
    db.collection('venues')
        .where('verificationStatus', '==', 'pending')
        .onSnapshot(snapshot => {
            loading.classList.add('hidden');
            requestList.innerHTML = '';
            
            if (snapshot.empty) {
                noRequests.classList.remove('hidden');
                return;
            }

            noRequests.classList.add('hidden');
            snapshot.forEach(doc => {
                const venue = doc.data();
                createRequestCard(doc.id, venue);
            });
        }, error => {
            console.error("Error fetching requests: ", error);
            loading.innerText = "Error loading requests. Check Firebase permissions.";
        });
}

// Create Request Card
function createRequestCard(id, venue) {
    const card = document.createElement('div');
    card.className = 'request-card';
    card.innerHTML = `
        <div class="card-header">
            <h3>${venue.name}</h3>
            <span class="status-badge pending">Pending</span>
        </div>
        <div class="card-body">
            <p><i class="fas fa-map-marker-alt"></i> ${venue.city}</p>
            <p><i class="fas fa-th-large"></i> ${venue.gameType}</p>
            <p><i class="fas fa-calendar-alt"></i> Submitted: ${new Date(venue.updatedAt?.seconds * 1000).toLocaleDateString() || 'Recently'}</p>
        </div>
        <div class="card-footer">
            <span class="text-tertiary">ID: ${id.substring(0, 8)}...</span>
        </div>
    `;
    card.onclick = () => openReviewModal(id, venue);
    requestList.appendChild(card);
}

// Open Review Modal
function openReviewModal(id, venue) {
    currentVenueId = id;
    modalVenueName.innerText = venue.name;
    adminNotes.value = '';
    
    // Set document images
    const docs = venue.verificationDocuments || [];
    docBusiness.src = docs[0] || 'https://via.placeholder.com/300?text=No+Document';
    docCnic.src = docs[1] || 'https://via.placeholder.com/300?text=No+Document';
    docBill.src = docs[2] || 'https://via.placeholder.com/300?text=No+Document';
    
    reviewModal.classList.remove('hidden');
}

// Close Modal
closeModal.onclick = () => reviewModal.classList.add('hidden');
window.onclick = (event) => {
    if (event.target == reviewModal) reviewModal.classList.add('hidden');
};

// Approve Venue
approveBtn.onclick = async () => {
    if (!currentVenueId) return;
    
    try {
        await db.collection('venues').doc(currentVenueId).update({
            isVerified: true,
            verificationStatus: 'approved',
            adminNotes: adminNotes.value || 'Venue verified successfully.',
            verificationDate: firebase.firestore.FieldValue.serverTimestamp()
        });
        alert('Venue approved successfully!');
        reviewModal.classList.add('hidden');
    } catch (error) {
        alert('Failed to approve venue: ' + error.message);
    }
};

// Reject Venue
rejectBtn.onclick = async () => {
    if (!currentVenueId) return;
    
    if (!adminNotes.value) {
        alert('Please provide feedback for rejection.');
        return;
    }

    try {
        await db.collection('venues').doc(currentVenueId).update({
            isVerified: false,
            verificationStatus: 'rejected',
            adminNotes: adminNotes.value,
            updatedAt: firebase.firestore.FieldValue.serverTimestamp()
        });
        alert('Venue rejected.');
        reviewModal.classList.add('hidden');
    } catch (error) {
        alert('Failed to reject venue: ' + error.message);
    }
};

// Logout (Mock)
logoutBtn.onclick = () => {
    auth.signOut().then(() => {
        window.location.reload();
    });
};
