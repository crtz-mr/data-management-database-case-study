CREATE DATABASE GreenwoodCulturalAssociation

CREATE TABLE Client (
	client_id INT IDENTITY PRIMARY KEY,
	client_name VARCHAR(100),
	client_phone_number VARCHAR(20) NOT NULL
)

CREATE TABLE Artist (
	artist_id INT IDENTITY PRIMARY KEY,
	artist_name VARCHAR(100),
	artist_email VARCHAR(100),
	artist_phone_number VARCHAR(20) NOT NULL,
	artist_specific_request VARCHAR(500)
)

CREATE TABLE Venue (
	venue_id INT IDENTITY PRIMARY KEY,
	venue_name VARCHAR(100),
	venue_capacity INTEGER NOT NULL,
	venue_location VARCHAR(250) NOT NULL,
	CONSTRAINT CK_Venue CHECK (venue_capacity in (60, 250, 600))
)

CREATE TABLE Event (
	event_id INT IDENTITY PRIMARY KEY,
	event_name VARCHAR(200),
	event_date DATE NOT NULL,
	event_time TIME NOT NULL,
	event_ticket_price DECIMAL NOT NULL,
	isCancelled BIT NOT NULL,
	venue_id INTEGER NOT NULL,
	event_type VARCHAR(50) NOT NULL,
	CONSTRAINT CK_Event CHECK (event_ticket_price > 0),
	CONSTRAINT CK_event_type CHECK (event_type in ('concert', 'theatre', 'dance', 'other')),
	CONSTRAINT Fk_event FOREIGN KEY (venue_id) REFERENCES Venue (venue_id)
)

CREATE TABLE Booking (
	booking_number VARCHAR(50) PRIMARY KEY,
	booking_date DATE NOT NULL,
	number_of_tickets INTEGER NOT NULL,
	booking_status VARCHAR(50) NOT NULL,
	event_id INTEGER NOT NULL, 
	client_id INTEGER NOT NULL,
	CONSTRAINT CK_Booking_Tickets CHECK (number_of_tickets > 0),
	CONSTRAINT CK_Booking_Status CHECK (booking_status in ('paid', 'unpaid', 'refunded')),
	CONSTRAINT Fk_eventId FOREIGN KEY (event_id) REFERENCES Event (event_id),
	CONSTRAINT Fk_clientId FOREIGN KEY (client_id) REFERENCES Client (client_id)
)

CREATE TABLE EventArtist (
	event_id INTEGER,
	artist_id INTEGER,
	CONSTRAINT Pk_performers PRIMARY KEY (event_id, artist_id),
	CONSTRAINT Fk_performers_event FOREIGN KEY (event_id) REFERENCES Event (event_id),
	CONSTRAINT Fk_performers_artist FOREIGN KEY (artist_id) REFERENCES Artist (artist_id)
)