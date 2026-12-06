module tb_REQ_ADDRESS_RECOGNITION;

    // Parameters
    localparam I2C_ADR = 7'b001_0000; // Address to match
    localparam CLK_PERIOD = 10; // Clock period for SCL

    // DUT signals
    reg scl;
    reg sda;
    wire sda_out;
    
    // Instantiate the DUT
    i2c_slave_model #(.I2C_ADR(I2C_ADR)) dut (
        .scl(scl),
        .sda(sda_out)
    );

    // Clock generation
    initial begin
        scl = 1'b1;
        forever #(CLK_PERIOD / 2) scl = ~scl;
    end

    // Drive SDA line
    assign sda = (sda_out) ? 1'bz : 1'b0; // Drive low when DUT wants to send data

    // Test procedure
    initial begin
        // Test address match for read operation
        test_address_match(1'b0); // R/W = 0 for write
        // Test address match for write operation
        test_address_match(1'b1); // R/W = 1 for read
        // Test address mismatch
        test_address_mismatch();
        
        // If all tests pass
        $display("PASS: [REQ_ADDRESS_RECOGNITION]");
        $finish;
    end

    // Task to test address match
    task test_address_match(input bit rw);
        reg [7:0] address;
        reg [7:0] expected_address;
        
        // Start condition
        sda = 1'b0; // Start condition
        #(CLK_PERIOD);
        sda = 1'b1; // Release SDA
        #(CLK_PERIOD);
        
        // Send address
        address = {I2C_ADR, rw}; // 7-bit address + R/W bit
        for (int i = 7; i >= 0; i--) begin
            sda = address[i]; // Send each bit
            #(CLK_PERIOD);
        end
        
        // Check acknowledgment
        if (!dut.my_adr) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Address match failed for address: %b", address);
        end
        
        // Acknowledge
        sda = 1'b0; // Acknowledge
        #(CLK_PERIOD);
        sda = 1'b1; // Release SDA
        #(CLK_PERIOD);
    endtask

    // Task to test address mismatch
    task test_address_mismatch();
        reg [7:0] address;
        
        // Start condition
        sda = 1'b0; // Start condition
        #(CLK_PERIOD);
        sda = 1'b1; // Release SDA
        #(CLK_PERIOD);
        
        // Send a different address
        address = 8'b000_0001; // Mismatched address
        for (int i = 7; i >= 0; i--) begin
            sda = address[i]; // Send each bit
            #(CLK_PERIOD);
        end
        
        // Check acknowledgment
        if (dut.my_adr) begin
            $fatal(1, "FAIL: [REQ_ADDRESS_RECOGNITION] Address match incorrectly for mismatched address: %b", address);
        end
        
        // Acknowledge (should not happen)
        sda = 1'b0; // Acknowledge
        #(CLK_PERIOD);
        sda = 1'b1; // Release SDA
        #(CLK_PERIOD);
    endtask

endmodule
