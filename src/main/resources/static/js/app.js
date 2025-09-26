document.addEventListener('DOMContentLoaded', function() {
    // Get DOM elements
    const apiResponse = document.getElementById('apiResponse');
    const tokenDisplay = document.getElementById('tokenDisplay');
    const showTokenBtn = document.getElementById('showTokenBtn');
    const getGreetingBtn = document.getElementById('getGreetingBtn');
    const getTokenInfoBtn = document.getElementById('getTokenInfoBtn');
    const getAdminGreetingBtn = document.getElementById('getAdminGreetingBtn');
    
    // Store the token info
    let accessToken = null;
    let tokenInfo = null;
    
    // Check if user is authenticated based on body attribute
    const isAuthenticated = document.body.getAttribute('data-authenticated') === 'true';
    console.log('Authentication status from body attribute:', isAuthenticated);
    
    // Function to get a cookie by name
    function getCookie(name) {
        console.log('Getting cookie:', name);
        console.log('Document cookies:', document.cookie);
        const value = `; ${document.cookie}`;
        const parts = value.split(`; ${name}=`);
        if (parts.length === 2) return parts.pop().split(';').shift();
        return null;
    }
    
    // Check if we have a JWT token in cookies
    const jwtCookie = getCookie('jwt_token');
    if (jwtCookie) {
        console.log('JWT token found in cookie');
        accessToken = jwtCookie;
    }
    
    // Add event listener for show/hide token button
    if (showTokenBtn) {
        showTokenBtn.addEventListener('click', function() {
            // Always check for a cookie when the button is clicked
            // This ensures we have the latest cookie state
            const jwtCookie = getCookie('jwt_token');
            if (jwtCookie && !accessToken) {
                accessToken = jwtCookie;
                console.log('JWT token found in cookie when show/hide button clicked');
            }
            
            if (tokenDisplay.style.display === 'none') {
                tokenDisplay.style.display = 'block';
                if (tokenInfo) {
                    // Format the token info for display
                    const displayInfo = {
                        access_token: tokenInfo.access_token.substring(0, 20) + '...',
                        token_type: tokenInfo.token_type,
                        expires_in: tokenInfo.expires_in + ' seconds',
                        username: tokenInfo.username,
                        name: tokenInfo.name,
                        email: tokenInfo.email,
                        stored_in_cookie: jwtCookie ? 'Yes' : 'No'
                    };
                    tokenDisplay.textContent = JSON.stringify(displayInfo, null, 2);
                } else if (accessToken) {
                    // If we have a token from cookie but no token info
                    const displayInfo = {
                        access_token: accessToken.substring(0, 20) + '...',
                        token_type: 'Bearer',
                        stored_in_cookie: jwtCookie ? 'Yes' : 'No',
                        note: 'Token found' + (jwtCookie ? ' in cookie' : '') + '. Click "Get Token Info" for more details.'
                    };
                    tokenDisplay.textContent = JSON.stringify(displayInfo, null, 2);
                } else {
                    tokenDisplay.textContent = 'No token available. Please get token info first.';
                }
            } else {
                tokenDisplay.style.display = 'none';
            }
        });
    }
    
    // Get token info button
    if (getTokenInfoBtn) {
        getTokenInfoBtn.addEventListener('click', function() {
            fetchTokenInfo();
        });
    }
    
    // Get greeting button
    if (getGreetingBtn) {
        getGreetingBtn.addEventListener('click', function() {
            fetchGreeting();
        });
    }
    
    // Get admin greeting button
    if (getAdminGreetingBtn) {
        getAdminGreetingBtn.addEventListener('click', function() {
            fetchAdminGreeting();
        });
    }
    
    // Function to fetch token info
    function fetchTokenInfo() {
        if (apiResponse) {
            apiResponse.textContent = 'Fetching token info...';
        }
        
        fetch('/api/v1/token/info')
            .then(response => {
                console.log('Token info response status:', response.status);
                if (!response.ok) {
                    return response.text().then(text => {
                        console.error('Token info error response:', text);
                        try {
                            return Promise.reject(JSON.parse(text));
                        } catch (e) {
                            return Promise.reject({ 
                                message: text || `Failed to get token info: ${response.status} ${response.statusText}` 
                            });
                        }
                    });
                }
                return response.json();
            })
            .then(data => {
                console.log('Token info retrieved successfully');
                
                // Store the token info for later use
                accessToken = data.access_token;
                tokenInfo = data;
                
                // Check if the token is stored in a cookie
                const jwtCookie = getCookie('jwt_token');
                const storedInCookie = jwtCookie !== null;
                
                // Update token display if it's visible
                if (tokenDisplay && tokenDisplay.style.display !== 'none') {
                    const displayInfo = {
                        access_token: tokenInfo.access_token.substring(0, 20) + '...',
                        token_type: tokenInfo.token_type,
                        expires_in: tokenInfo.expires_in + ' seconds',
                        username: tokenInfo.username,
                        name: tokenInfo.name,
                        email: tokenInfo.email,
                        stored_in_cookie: storedInCookie ? 'Yes' : 'No'
                    };
                    tokenDisplay.textContent = JSON.stringify(displayInfo, null, 2);
                }
                
                // Update API response
                if (apiResponse) {
                    apiResponse.textContent = 'Token info retrieved successfully:\n\n' + 
                                            JSON.stringify({
                                                token_type: data.token_type,
                                                expires_in: data.expires_in + ' seconds',
                                                username: data.username,
                                                name: data.name,
                                                email: data.email,
                                                stored_in_cookie: storedInCookie ? 'Yes' : 'No'
                                            }, null, 2);
                }
            })
            .catch(error => {
                console.error('Error fetching token info:', error);
                
                if (apiResponse) {
                    if (error.message) {
                        apiResponse.textContent = 'Error: ' + error.message;
                    } else if (error.error) {
                        apiResponse.textContent = 'Error: ' + error.error + '\n' + (error.error_description || '');
                    } else {
                        apiResponse.textContent = 'Error: ' + JSON.stringify(error, null, 2);
                    }
                    
                    // Display error message
                    if (error.status === 401 || error.status === 403 || 
                        (error.message && (error.message.includes('401') || error.message.includes('403')))) {
                        apiResponse.textContent += '\n\nYou need to login first.';
                    }
                }
                
                if (tokenDisplay && tokenDisplay.style.display !== 'none') {
                    tokenDisplay.textContent = 'Error fetching token: ' + 
                                              (error.message || JSON.stringify(error));
                }
            });
    }
    
    // Function to fetch greeting
    function fetchGreeting() {
        if (apiResponse) {
            apiResponse.textContent = 'Loading...';
            
            // Check if we have a JWT token in cookies (in case it was updated)
            const jwtCookie = getCookie('jwt_token');
            if (jwtCookie && !accessToken) {
                accessToken = jwtCookie;
                console.log('JWT token found in cookie before API call');
            }
            
            // Prepare headers with authorization if token is available
            const headers = {};
            if (accessToken) {
                headers['Authorization'] = 'Bearer ' + accessToken;
                console.log('Using access token for API call');
            } else {
                console.log('No access token in variable, relying on cookie authentication');
            }
            
            fetch('/api/v1/greetings', {
                headers: headers
            })
                .then(response => {
                    console.log('Greeting API response status:', response.status);
                    if (!response.ok) {
                        return response.text().then(text => {
                            console.error('Greeting API error response:', text);
                            try {
                                return Promise.reject(JSON.parse(text));
                            } catch (e) {
                                return Promise.reject({ 
                                    message: text || `Network response was not ok: ${response.status} ${response.statusText}` 
                                });
                            }
                        });
                    }
                    return response.json();
                })
                .then(data => {
                    apiResponse.textContent = JSON.stringify(data, null, 2);
                })
                .catch(error => {
                    console.error('Error fetching greeting:', error);
                    
                    if (error.message) {
                        apiResponse.textContent = 'Error: ' + error.message;
                    } else if (error.error) {
                        apiResponse.textContent = 'Error: ' + error.error + '\n' + (error.error_description || '');
                    } else {
                        apiResponse.textContent = 'Error: ' + JSON.stringify(error, null, 2);
                    }
                    
                    // Display error message
                    if (error.status === 401 || error.status === 403 || 
                        (error.message && (error.message.includes('401') || error.message.includes('403')))) {
                        apiResponse.textContent += '\n\nThis endpoint requires authentication. ' + 
                                                 'Please click "Get Token Info" first.';
                    }
                });
        }
    }
    
    // Function to fetch admin greeting
    function fetchAdminGreeting() {
        if (apiResponse) {
            apiResponse.textContent = 'Loading...';
            
            // Check if we have a JWT token in cookies (in case it was updated)
            const jwtCookie = getCookie('jwt_token');
            if (jwtCookie && !accessToken) {
                accessToken = jwtCookie;
                console.log('JWT token found in cookie before admin API call');
            }
            
            // Prepare headers with authorization if token is available
            const headers = {};
            if (accessToken) {
                headers['Authorization'] = 'Bearer ' + accessToken;
                console.log('Using access token for admin API call');
            } else {
                console.log('No access token in variable, relying on cookie authentication for admin endpoint');
            }
            
            fetch('/api/v1/greetings/admin', {
                headers: headers
            })
                .then(response => {
                    if (!response.ok) {
                        return response.text().then(text => {
                            try {
                                return Promise.reject(JSON.parse(text));
                            } catch (e) {
                                return Promise.reject({ 
                                    message: text || `Network response was not ok: ${response.status} ${response.statusText}` 
                                });
                            }
                        });
                    }
                    return response.json();
                })
                .then(data => {
                    apiResponse.textContent = JSON.stringify(data, null, 2);
                })
                .catch(error => {
                    console.error('Error fetching admin greeting:', error);
                    
                    if (error.message) {
                        apiResponse.textContent = 'Error: ' + error.message;
                    } else if (error.error) {
                        apiResponse.textContent = 'Error: ' + error.error + '\n' + (error.error_description || '');
                    } else {
                        apiResponse.textContent = 'Error: ' + JSON.stringify(error, null, 2);
                    }
                    
                    // Display error message
                    if (error.status === 401 || error.status === 403 || 
                        (error.message && (error.message.includes('401') || error.message.includes('403')))) {
                        apiResponse.textContent += '\n\nThis endpoint requires the admin role.';
                    }
                });
        }
    }
});
