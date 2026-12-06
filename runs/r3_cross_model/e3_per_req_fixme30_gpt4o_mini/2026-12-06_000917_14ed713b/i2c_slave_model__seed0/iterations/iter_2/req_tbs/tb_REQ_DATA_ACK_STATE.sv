module tb_REQ_DATA_ACK_STATE;

    // DUT signals
    logic scl;
    logic sda;
    
    // DUT instance
    i2c_slave_model dut (
        .scl(scl),
        .sda(sda)
    );

    // Clock generation
    initial begin
        scl = 0;
        forever #5 scl = ~scl; // 100MHz clock
    end

    // SDA control
    initial begin
        sda = 1'bz; // High impedance
    end

    // Task to send a start condition
    task send_start;
        begin
            sda = 1; #1; // Ensure SDA is high
            scl = 0; #1; // Ensure SCL is low
            sda = 0; #1; // Pull SDA low to signal start
            scl = 1; #1; // Pull SCL high
        end
    endtask

    // Task to send a stop condition
    task send_stop;
        begin
            sda = 0; #1; // Ensure SDA is low
            scl = 1; #1; // Ensure SCL is high
            sda = 1; #1; // Pull SDA high to signal stop
        end
    endtask

    // Task to send a byte and receive acknowledgment
    task send_byte(input logic [7:0] byte);
        integer i;
        begin
            for (i = 0; i < 8; i++) begin
                sda = byte[7-i]; // Send MSB first
                #1; // Wait for SCL to go high
                scl = 1; #1; // Clock high
                scl = 0; #1; // Clock low
            end
            sda = 1'bz; // Release SDA for ACK
            #1; // Wait for SCL to go high
            scl = 1; #1; // Clock high
            // Check for ACK
            if (sda !== 0) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] No ACK received after sending byte");
            end
            scl = 0; #1; // Clock low
        end
    endtask

    // Task to perform read operation
    task read_operation(input logic [6:0] address);
        begin
            send_start();
            send_byte({address, 1'b0}); // Send address with write bit
            send_byte(8'h00); // Send memory address (dummy)
            send_byte(8'hAA); // Write data (dummy)
            send_start(); // Restart for read
            send_byte({address, 1'b1}); // Send address with read bit
            // Read data
            sda = 1'bz; // Release SDA for data
            #1; // Wait for SCL to go high
            scl = 1; #1; // Clock high
            // Wait for data to stabilize
            #1; // Additional delay for data stability
            // Check received data (dummy check)
            if (sda !== 8'hAA) begin
                $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Read data mismatch");
            end
            scl = 0; #1; // Clock low
            send_stop();
        end
    endtask

    // Task to perform write operation
    task write_operation(input logic [6:0] address);
        begin
            send_start();
            send_byte({address, 1'b0}); // Send address with write bit
            send_byte(8'h55); // Write data
            send_stop();
        end
    endtask

    // Test sequence
    initial begin
        // Test read_continue
        read_operation(7'b0010000);
        // Check state after read operation
        #10; // Wait for DUT to settle
        if (dut.state !== dut.data) begin
            $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Expected state=data after read_continue");
        end

        // Test read_stop
        send_start();
        send_byte({7'b0010000, 1'b1}); // Send address with read bit
        send_stop();
        // Check state after stop
        #10; // Wait for DUT to settle
        if (dut.state !== dut.idle) begin
            $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Expected state=idle after read_stop");
        end

        // Test write_continue
        write_operation(7'b0010000);
        // Check state after write operation
        #10; // Wait for DUT to settle
        if (dut.state !== dut.data) begin
            $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Expected state=data after write_continue");
        end

        // End of tests
        $display("PASS: [REQ_DATA_ACK_STATE]");
        $finish;
    end

endmodule
