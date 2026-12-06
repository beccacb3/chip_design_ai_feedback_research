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
            #5; // Hold the value for a clock cycle
        end
    endtask

    // Task to send a byte over I2C
    task send_byte(input logic [7:0] byte);
        integer i;
        begin
            for (i = 0; i < 8; i++) begin
                drive_sda(byte[7 - i]); // Send MSB first
                @(posedge scl); // Wait for clock edge
            end
            drive_sda(1'b1); // Release SDA for ACK
            @(posedge scl); // Wait for clock edge
            if (sda == 0) begin // Check for ACK
                // Acknowledged
            end else begin
                $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] No ACK received after sending byte");
            end
        end
    endtask

    // Test procedure
    initial begin
        // Reset the DUT
        sda = 1'b1; // SDA high
        @(posedge scl); // Wait for clock
        drive_sda(1'b0); // Start condition
        @(posedge scl);
        
        // Send address with write bit (0)
        send_byte({dut.I2C_ADR, 1'b0}); // Send address with R/W bit

        // Test valid memory address reception
        for (int addr = 0; addr < 16; addr++) begin
            send_byte(addr); // Send memory address
            @(posedge scl); // Wait for clock edge
            if (sda == 0) begin // Check for ACK
                // Acknowledged valid address
            end else begin
                $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Valid address %0d not acknowledged", addr);
            end
        end

        // Test out of range address reception
        send_byte(8'hFF); // Send out of range address
        @(posedge scl); // Wait for clock edge
        if (sda != 1'b1) begin // Check for no ACK
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Out of range address not rejected");
        end

        // Test rejected address
        send_byte(8'h10); // Send another out of range address
        @(posedge scl); // Wait for clock edge
        if (sda != 1'b1) begin // Check for no ACK
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Address %0d not rejected", 8'h10);
        end

        // Stop condition
        drive_sda(1'b0); // SDA low
        @(posedge scl);
        drive_sda(1'b1); // SDA high
        @(posedge scl); // Wait for clock edge

        $display("PASS: [REQ_MEMORY_ADDRESS_RECEPTION]");
        $finish;
    end

endmodule
