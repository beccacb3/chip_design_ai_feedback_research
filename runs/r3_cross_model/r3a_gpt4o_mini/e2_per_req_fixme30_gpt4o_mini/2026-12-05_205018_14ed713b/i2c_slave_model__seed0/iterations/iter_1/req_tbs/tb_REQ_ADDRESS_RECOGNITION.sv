module tb_REQ_ADDRESS_RECOGNITION;

    // DUT signals
    logic scl;
    logic sda;

    // Instantiate the DUT
    i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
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
            // Drive SDA based on the value
            if (value === 1'b0) begin
                sda = 1'b0; // Drive low for ACK
            end else begin
                sda = 1'bz; // High impedance for reading
            end
            #5; // Hold the value for a clock cycle
        end
    endtask

    // Task to perform a start condition
    task start_condition();
        begin
            drive_sda(1); // SDA high
            #5;
            drive_sda(0); // SDA low
            #5; // Hold start condition
        end
    endtask

    // Task to perform a stop condition
    task stop_condition();
        begin
            drive_sda(0); // SDA low
            #5;
            drive_sda(1); // SDA high
            #5; // Hold stop condition
        end
    endtask

    // Task to send an address
    task send_address(input logic [6:0] address, input logic rw);
        integer i;
        logic [7:0] addr_byte;
        addr_byte = {address, rw}; // Combine address and R/W bit
        for (i = 7; i >= 0; i--) begin
            drive_sda(addr_byte[i]); // Send each bit
            @(posedge scl); // Wait for clock edge
        end
        // Wait for acknowledgment
        @(posedge scl);
        if (sda !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] No ACK after address match");
        end
    endtask

    // Task to check address recognition
    task check_address_recognition();
        // Test case 1: Address match with read
        start_condition();
        send_address(7'b001_0000, 1'b0); // Address match, R/W = 0 (write)
        stop_condition();

        // Test case 2: Address match with write
        start_condition();
        send_address(7'b001_0000, 1'b1); // Address match, R/W = 1 (read)
        stop_condition();

        // Test case 3: Address mismatch
        start_condition();
        send_address(7'b001_0001, 1'b0); // Address mismatch, R/W = 0 (write)
        stop_condition();
        
        // Check if my_adr is low (indicating no match)
        @(posedge scl);
        if (dut.my_adr !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Address mismatch incorrectly recognized");
        end
    endtask

    // Initial block to run tests
    initial begin
        // Initialize SDA as high impedance (not driven)
        sda = 1'bz;

        // Run address recognition checks
        check_address_recognition();

        // If all checks pass
        $display("PASS: [REQ_ADDRESS_RECOGNITION]");
        $finish;
    end

endmodule
