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
            sda = 0; // Pull SDA low
            @(posedge scl); // Wait for SCL to go high
            @(negedge scl); // Wait for SCL to go low
        end
    endtask

    // Task to send a stop condition
    task send_stop;
        begin
            @(negedge scl); // Wait for SCL to go low
            sda = 0; // Pull SDA low
            @(posedge scl); // Wait for SCL to go high
            sda = 1; // Release SDA
        end
    endtask

    // Task to write a byte
    task write_byte(input logic [7:0] byte);
        integer i;
        begin
            for (i = 0; i < 8; i++) begin
                sda = byte[7 - i]; // Send MSB first
                @(posedge scl); // Wait for SCL to go high
                @(negedge scl); // Wait for SCL to go low
            end
            sda = 1'bz; // Release SDA for ACK
            @(posedge scl); // Wait for SCL to go high
            @(negedge scl); // Wait for SCL to go low
        end
    endtask

    // Task to read a byte
    task read_byte(output logic [7:0] byte);
        integer i;
        begin
            byte = 8'b0;
            sda = 1'bz; // Release SDA for reading
            for (i = 0; i < 8; i++) begin
                @(posedge scl); // Wait for SCL to go high
                byte[7 - i] = sda; // Read bit
                @(negedge scl); // Wait for SCL to go low
            end
            sda = 0; // Send ACK
            @(posedge scl); // Wait for SCL to go high
            @(negedge scl); // Wait for SCL to go low
            sda = 1'bz; // Release SDA
        end
    endtask

    // Test procedure
    initial begin
        // Test case 1: Read operation with continue
        send_start();
        write_byte(8'b00100000); // Address with R/W bit 0 (write)
        write_byte(8'h00); // Memory address
        write_byte(8'hAA); // Data to write
        send_stop();

        // Start read operation
        send_start();
        write_byte(8'b00100001); // Address with R/W bit 1 (read)
        logic [7:0] read_data;
        read_byte(read_data); // Read data
        if (read_data !== 8'hAA) begin
            $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Expected data 0xAA, got 0x%0h", read_data);
        end

        // Send ACK to continue reading
        sda = 0; // Acknowledge
        @(posedge scl);
        @(negedge scl);
        sda = 1'bz; // Release SDA

        // Read again
        read_byte(read_data);
        if (read_data !== 8'hAA) begin
            $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Expected data 0xAA, got 0x%0h", read_data);
        end

        // Send stop condition
        send_stop();

        // Test case 2: Write operation with continue
        send_start();
        write_byte(8'b00100000); // Address with R/W bit 0 (write)
        write_byte(8'h01); // Memory address
        write_byte(8'hBB); // Data to write
        send_stop();

        // Start read operation
        send_start();
        write_byte(8'b00100001); // Address with R/W bit 1 (read)
        read_byte(read_data); // Read data
        if (read_data !== 8'hBB) begin
            $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Expected data 0xBB, got 0x%0h", read_data);
        end

        // Send ACK to continue writing
        sda = 0; // Acknowledge
        @(posedge scl);
        @(negedge scl);
        sda = 1'bz; // Release SDA

        // Write again
        write_byte(8'hCC); // Write new data
        send_stop();

        // Final read to verify new data
        send_start();
        write_byte(8'b00100001); // Address with R/W bit 1 (read)
        read_byte(read_data); // Read data
        if (read_data !== 8'hCC) begin
            $fatal(1, "FAIL: [REQ_DATA_ACK_STATE] Expected data 0xCC, got 0x%0h", read_data);
        end
        send_stop();

        // All tests passed
        $display("PASS: [REQ_DATA_ACK_STATE]");
        $finish;
    end

endmodule
