module tb_REQ_MEMORY_ADDRESS_RECEPTION;

    // DUT signals
    logic scl;
    logic sda;
    
    // Instantiate the DUT
    i2c_slave_model dut (
        .scl(scl),
        .sda(sda)
    );

    // Clock generation
    initial begin
        scl = 0;
        forever #5 scl = ~scl; // 100MHz clock
    end

    // Task to drive SDA line
    task drive_sda(input logic value);
        begin
            sda = value;
            #5; // Wait for a clock cycle
        end
    endtask

    // Task to send a byte
    task send_byte(input logic [7:0] byte);
        integer i;
        begin
            for (i = 0; i < 8; i++) begin
                drive_sda(byte[7 - i]); // Send MSB first
                @(posedge scl); // Wait for clock edge
            end
            // Release SDA for ACK
            drive_sda(1'bz);
            @(posedge scl); // Wait for clock edge
            // Check for ACK
            if (sda !== 1'b0) begin
                $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] No ACK received after address byte.");
            end
            // Release SDA after ACK
            drive_sda(1'bz);
        end
    endtask

    // Test procedure
    initial begin
        // Reset DUT
        sda = 1'b1; // Idle state for SDA
        @(posedge scl); // Wait for clock edge
        drive_sda(1'b0); // Start condition
        @(posedge scl); // Wait for clock edge

        // Test valid memory address reception
        send_byte(8'b00100000); // Address byte (valid)
        send_byte(8'b00001111); // Memory address (valid)
        // Check if the DUT acknowledged the memory address
        @(posedge scl);
        if (sda !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Valid memory address not acknowledged.");
        end

        // Test out-of-range memory address reception
        send_byte(8'b00100000); // Address byte (valid)
        send_byte(8'b00010000); // Memory address (out of range)
        // Check if the DUT did not acknowledge the out-of-range address
        @(posedge scl);
        if (sda === 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Out-of-range memory address incorrectly acknowledged.");
        end

        // Test rejected address
        send_byte(8'b00100000); // Address byte (valid)
        send_byte(8'b00000000); // Memory address (valid)
        // Check if the DUT acknowledged the memory address
        @(posedge scl);
        if (sda !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Valid memory address not acknowledged.");
        end

        // End of tests
        $display("PASS: [REQ_MEMORY_ADDRESS_RECEPTION]");
        $finish;
    end

endmodule
