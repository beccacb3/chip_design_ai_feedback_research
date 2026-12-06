module tb_REQ_ADDRESS_RECOGNITION;

    // Parameters
    localparam I2C_ADR = 7'b001_0000; // Address to match
    localparam CLK_PERIOD = 10; // Clock period for SCL

    // DUT signals
    reg scl;
    wire sda; // SDA is driven by the DUT
    reg sda_driver; // Local driver for SDA

    // Instantiate the DUT
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda)
    );

    // Clock generation
    initial begin
        scl = 1'b1;
        forever #(CLK_PERIOD / 2) scl = ~scl;
    end

    // Drive SDA line based on the local driver
    assign sda = sda_driver ? 1'b0 : 1'bz; // Drive low when DUT wants to send data

    // Test scenarios
    initial begin
        // Test address match for read operation
        test_address_match(1'b0, I2C_ADR); // Address match, R/W = 0 (read)
        // Test address match for write operation
        test_address_match(1'b1, I2C_ADR); // Address match, R/W = 1 (write)
        // Test address mismatch
        test_address_mismatch(7'b001_0001); // Address mismatch

        // If all tests pass
        $display("PASS: [REQ_ADDRESS_RECOGNITION]");
        $finish;
    end

    // Task to test address match
    task test_address_match(input bit rw, input [6:0] address);
        reg [7:0] addr_byte;
        begin
            // Generate start condition
            sda_driver = 1'b1; #(CLK_PERIOD); // SDA high
            sda_driver = 1'b0; #(CLK_PERIOD); // SDA low (start condition)
            @(posedge scl); // Wait for SCL to go high

            // Send address byte
            addr_byte = {address, rw}; // Combine address and R/W bit
            for (int i = 7; i >= 0; i--) begin
                sda_driver = addr_byte[i]; // Send each bit
                @(posedge scl); // Wait for SCL to go high
            end

            // Wait for acknowledgment
            @(posedge scl); // Wait for SCL to stabilize
            #(CLK_PERIOD); // Additional delay for DUT processing
            if (!sda) begin
                // Acknowledgment received
                // Check if my_adr is asserted
                if (dut.my_adr !== 1'b1) begin
                    $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Address match not acknowledged for address %b and R/W %b", address, rw);
                end
            end else begin
                $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] No acknowledgment received for address %b and R/W %b", address, rw);
            end

            // Generate stop condition
            sda_driver = 1'b0; #(CLK_PERIOD); // SDA low
            @(posedge scl);
            sda_driver = 1'b1; #(CLK_PERIOD); // SDA high (stop condition)
        end
    endtask

    // Task to test address mismatch
    task test_address_mismatch(input [6:0] address);
        reg [7:0] addr_byte;
        begin
            // Generate start condition
            sda_driver = 1'b1; #(CLK_PERIOD); // SDA high
            sda_driver = 1'b0; #(CLK_PERIOD); // SDA low (start condition)
            @(posedge scl); // Wait for SCL to go high

            // Send address byte
            addr_byte = {address, 1'b0}; // Send address with R/W = 0 (read)
            for (int i = 7; i >= 0; i--) begin
                sda_driver = addr_byte[i]; // Send each bit
                @(posedge scl); // Wait for SCL to go high
            end

            // Wait for acknowledgment
            @(posedge scl); // Wait for SCL to stabilize
            #(CLK_PERIOD); // Additional delay for DUT processing
            if (sda) begin
                // No acknowledgment should be received
                if (dut.my_adr === 1'b1) begin
                    $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Address mismatch incorrectly acknowledged for address %b", address);
                end
            end else begin
                // Acknowledgment received, which is incorrect
                $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Acknowledgment received for mismatched address %b", address);
            end

            // Generate stop condition
            sda_driver = 1'b0; #(CLK_PERIOD); // SDA low
            @(posedge scl);
            sda_driver = 1'b1; #(CLK_PERIOD); // SDA high (stop condition)
        end
    endtask

endmodule
