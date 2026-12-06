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

    // Task to send a byte with acknowledgment
    task send_byte(input logic [7:0] byte);
        integer i;
        begin
            for (i = 7; i >= 0; i--) begin
                drive_sda(byte[i]); // Send each bit
                #5; // Wait for SCL to go high
                scl = 1; // Clock high
                #5; // Wait for SCL to go low
                scl = 0; // Clock low
            end
            // Acknowledge bit
            drive_sda(0); // Drive SDA low for ACK
            #5; // Wait for SCL to go high
            scl = 1; // Clock high
            #5; // Wait for SCL to go low
            scl = 0; // Clock low
        end
    endtask

    // Test procedure
    initial begin
        // Reset the DUT
        sda = 1; // SDA high
        #10; // Wait for a moment

        // Start condition
        drive_sda(0); // Drive SDA low for start condition
        #5; // Wait for SCL to go high
        scl = 1; // Clock high
        #5; // Wait for SCL to go low
        scl = 0; // Clock low

        // Send address (write operation)
        send_byte(8'b00100000); // Address with R/W bit = 0

        // Test valid memory address reception
        send_byte(8'b00001111); // Valid memory address (0-15)
        #10; // Wait for SCL to settle
        if (sda !== 0) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Expected ACK for valid memory address.");
        end

        // Test out of range memory address reception
        send_byte(8'b00010000); // Invalid memory address (16)
        #10; // Wait for SCL to settle
        if (sda !== 1) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Unexpected ACK for out of range memory address.");
        end

        // Test rejected address
        send_byte(8'b11111111); // Invalid address
        #10; // Wait for SCL to settle
        if (sda !== 1) begin
            $fatal(1, "FAIL: [REQ_MEMORY_ADDRESS_RECEPTION] Unexpected ACK for rejected address.");
        end

        // End of tests
        $display("PASS: [REQ_MEMORY_ADDRESS_RECEPTION]");
        $finish;
    end

endmodule
