CREATE INDEX IX_Event_EventDate
ON Event(event_date);

CREATE INDEX IX_Event_EventName
ON Event(event_name);

CREATE INDEX IX_Event_EventType_EventDate
ON Event(event_type, event_date);

CREATE INDEX IX_Booking_EventID
ON Booking(event_id);

CREATE INDEX IX_Booking_ClientID
ON Booking(client_id);

CREATE INDEX IX_Booking_Status_Date
ON Booking(booking_status, booking_date);

CREATE INDEX IX_EventArtist_ArtistID
ON EventArtist(artist_id);


