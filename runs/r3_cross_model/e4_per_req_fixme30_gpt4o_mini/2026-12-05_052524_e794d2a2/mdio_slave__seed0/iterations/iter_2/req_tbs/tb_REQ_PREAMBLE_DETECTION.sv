module tb_REQ_PREAMBLE_DETECTION;

    // Parameters
    localparam DEV_ADDR = 5'b00001; // Example device address

    // DUT signals
    reg reset;
    reg mdc;
    reg [4:0] dev_addr;
    reg [15:0] reg_din;
    wire [4:0] reg_addr;
    wire reg_read;
    wire reg_write;
    wire [15:0] reg_dout;
    logic mdio; // Changed to logic for inout compatibility

    // Instantiate the DUT
    mdio_slave dut (
        .reset(reset),
        .mdc(mdc),
        .mdio(mdio),
        .dev_addr(DEV_ADDR),
        .reg_addr(reg_addr),
        .reg_read(reg_read),
        .reg_write(reg_write),
        .reg_dout(reg_dout),
        .reg_din(reg_din)
    );

    // Clock generation
    initial begin
        mdc = 0;
        forever #5 mdc = ~mdc; // 10 time units clock period
    end

    // Test procedure
    initial begin
        reset = 1;
        #10 reset = 0; // Release reset
        #10;

        // Test cases for preamble detection
        test_preamble_detection();
        
        $display("PASS: [REQ_PREAMBLE_DETECTION]");
        $finish;
    end

    task test_preamble_detection();
        // Test preamble detection
        // Preamble: 32 ones followed by start sequence (01)
        // Send preamble
        send_mdio_bits(32'b11111111111111111111111111111111); // 32 ones
        send_mdio_bits(2'b01); // Start sequence
        #10; // Wait for the DUT to process

        // Check if the DUT has detected the preamble
        if (!dut.reg_read && !dut.reg_write) 
            $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] preamble_start failed");

        // Check for preamble ones
        if (dut.cnt_32 != 32) 
            $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] preamble_ones failed");

        // Check start bit zero
        if (mdio !== 1'b0) 
            $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] start_bit_zero failed");

        // Check start bit one
        if (mdio !== 1'b1) 
            $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] start_bit_one failed");

        // Check opcode first bit (assuming read operation)
        send_mdio_bits(2'b10); // Read opcode
        #10; // Wait for DUT to process
        if (mdio !== 1'b1) 
            $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] opcode_first_bit failed");

        // Check opcode second bit
        if (mdio !== 1'b0) 
            $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] opcode_second_bit failed");

        // Check preamble complete
        if (dut.cnt_32 != 34) 
            $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] preamble_complete failed");

        // Test interrupted preamble
        reset = 1; #10 reset = 0; // Reset DUT
        send_mdio_bits(32'b11111111111111111111111111111111); // 32 ones
        send_mdio_bits(2'b00); // Invalid start sequence
        #10; // Wait for DUT to process
        if (dut.reg_read || dut.reg_write) 
            $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] interrupted_preamble failed");

        // Test invalid second start bit
        send_mdio_bits(32'b11111111111111111111111111111111); // 32 ones
        send_mdio_bits(2'b10); // Valid start sequence
        send_mdio_bits(2'b00); // Invalid opcode
        #10; // Wait for DUT to process
        if (dut.reg_read || dut.reg_write) 
            $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] invalid_second_start_bit failed");

        // Test write opcode first bit
        send_mdio_bits(2'b01); // Write opcode
        #10; // Wait for DUT to process
        if (mdio !== 1'b0) 
            $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] write_opcode_first_bit failed");

        // Test write opcode second bit
        if (mdio !== 1'b1) 
            $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] write_opcode_second_bit failed");

        // Test invalid read opcode
        send_mdio_bits(2'b11); // Invalid read opcode
        #10; // Wait for DUT to process
        if (dut.reg_read) 
            $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] invalid_read_opcode failed");

        // Test invalid write opcode
        send_mdio_bits(2'b01); // Write opcode
        #10; // Wait for DUT to process
        if (!dut.reg_write) 
            $fatal(1, "FAIL: [REQ_PREAMBLE_DETECTION] invalid_write_opcode failed");
    endtask

    task send_mdio_bits(input logic [31:0] bits);
        integer i;
        for (i = 31; i >= 0; i--) begin
            @(posedge mdc);
            mdio = bits[i];
        end
    endtask

endmodule
