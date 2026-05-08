from flask import Flask, request, jsonify
from flask_mysqldb import MySQL
from flask_cors import CORS


app = Flask(__name__)
CORS(app)


app.config['MYSQL_HOST'] = 'localhost'
app.config['MYSQL_USER'] = 'root'
app.config['MYSQL_PASSWORD'] = 'Adioracle06!'
app.config['MYSQL_DB'] = 'ConcertManagementSystem'  # Ensure this matches your DB name

mysql = MySQL(app)

@app.route('/events', methods=['GET'])
def get_events():
    cur = mysql.connection.cursor()
    cur.execute("SELECT * FROM Events")
    rows = cur.fetchall()
    
    events = []
    for row in rows:
        events.append({
            'event_id': row[0],
            'event_name': row[1],
            'event_date': str(row[2]), # Convert date to string for JSON
            'venue': row[3],
            'total_seats': row[4],
            'available_seats': row[5],
            'ticket_price': float(row[6])
        })
    cur.close()
    return jsonify(events)

@app.route('/add-event', methods=['POST'])
def add_event():
    data = request.json
    cur = mysql.connection.cursor()
    cur.execute(
        """
        INSERT INTO Events(
            event_name,
            event_date,
            venue,
            total_seats,
            available_seats,
            ticket_price,
            artist_id
        )
        VALUES(%s, %s, %s, %s, %s, %s, %s)
        """,
        (
            data['event_name'],
            data['event_date'],
            data['venue'],
            data['total_seats'],
            data['available_seats'],
            data['ticket_price'],
            data['artist_id']
        )
    )
    mysql.connection.commit()
    cur.close()
    return jsonify({'message': 'Event Added Successfully'})

@app.route('/book-ticket', methods=['POST'])
def book_ticket():
    data = request.json
    cur = mysql.connection.cursor()
    
    # Ensure the stored procedure 'BookTickets' exists in your MySQL DB
    cur.callproc('BookTickets', (
        data['user_id'],
        data['event_id'],
        data['tickets'],
        data['payment_method']
    ))
    
    mysql.connection.commit()
    cur.close()
    return jsonify({'message': 'Booking Successful'})

if __name__ == '__main__':
    app.run(debug=True)