`timescale 1ns / 1ps

module tb_REQ_FRAME_COUNTER;

    // DUT signals
    reg        reset;
    reg        mdc;
    wire       mdio;
    reg  [4:0] dev_addr;
    wire [4:0] reg_addr;
    wire       reg_read;
    wire       reg_write;
    wire [15:0] reg_dout;
    reg  [15:0] reg_din;

    // Testbench control signals
    reg        tb_mdio_drive;
    reg        tb_mdio_val;

    // Bidirectional MDIO handling
    assign mdio = tb_mdio_drive ? tb_mdio_val : 1'bz;

    // DUT instantiation
    mdio_slave dut (
        .reset    (reset),
        .mdc      (mdc),
        .mdio     (mdio),
        .dev_addr (dev_addr),
        .reg_addr (reg_addr),
        .reg_read (reg_read),
        .reg_write(reg_write),
        .reg_dout (reg_dout),
        .reg_din  (reg_din)
    );

    // Clock generation: 10ns period (5ns high, 5ns low)
    always #5 mdc = ~mdc;

    // Internal DUT state probing via hierarchical paths
    wire [4:0] dut_cnt_32;
    wire       dut_ok_5;
    wire       dut_ok_10;
    wire       dut_ok_16;
    wire       dut_ok_32;

    assign dut_cnt_32 = dut.cnt_32;
    assign dut_ok_5   = dut.ok_5;
    assign dut_ok_10  = dut.ok_10;
    assign dut_ok_16  = dut.ok_16;
    assign dut_ok_32  = dut.ok_32;

    // Task to drive MDIO bits (MSB first)
    task drive_mdio_bits;
        input [31:0] data;
        input integer num_bits;
        integer i;
        begin
            for (i = num_bits - 1; i >= 0; i = i - 1) begin
                @(negedge mdc);
                tb_mdio_drive = 1'b1;
                tb_mdio_val   = data[i];
            end
            @(negedge mdc);
            tb_mdio_drive = 1'b0;
        end
    endtask

    // Task to send a complete write frame
    task send_write_frame;
        input [4:0]  phy_addr;
        input [4:0]  reg_addr_val;
        input [15:0] write_data;
        reg [31:0] frame_bits;
        begin
            frame_bits[31]    = 1'b1;  // PRE
            frame_bits[30]    = 1'b0;  // ST[1]
            frame_bits[29]    = 1'b1;  // ST[0]
            frame_bits[28]    = 1'b0;  // OP[1] (write = 01)
            frame_bits[27]    = 1'b1;  // OP[0]
            frame_bits[26:22] = phy_addr;
            frame_bits[21:17] = reg_addr_val;
            frame_bits[16]    = 1'b1;  // TA[1]
            frame_bits[15]    = 1'b0;  // TA[0]
            frame_bits[14:0]  = write_data[15:1];

            drive_mdio_bits(frame_bits, 32);

            // Send the final data bit (DATA[0])
            @(negedge mdc);
            tb_mdio_drive = 1'b1;
            tb_mdio_val   = write_data[0];
            @(negedge mdc);
            tb_mdio_drive = 1'b0;
        end
    endtask

    // Task to apply reset
    task apply_reset;
        begin
            @(negedge mdc);
            reset = 1'b1;
            @(negedge mdc);
            reset = 1'b0;
            @(negedge mdc);
        end
    endtask

    // Task to check counter value
    task check_counter;
        input [4:0]  expected_value;
        input [31:0] cycle_count;
        input [1023:0] context;
        begin
            if (dut_cnt_32 !== expected_value) begin
                $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Counter mismatch at cycle %0d in context '%0s'. Expected %0d, got %0d",
                       cycle_count, context, expected_value, dut_cnt_32);
            end
        end
    endtask

    // Task to check flag values
    task check_flags;
        input        expected_ok_5;
        input        expected_ok_10;
        input        expected_ok_16;
        input        expected_ok_32;
        input [31:0] cycle_count;
        input [1023:0] context;
        begin
            if (dut_ok_5 !== expected_ok_5) begin
                $fatal(1, "FAIL: [REQ_FRAME_COUNTER] ok_5 mismatch at cycle %0d in context '%0s'. Expected %b, got %b",
                       cycle_count, context, expected_ok_5, dut_ok_5);
            end
            if (dut_ok_10 !== expected_ok_10) begin
                $fatal(1, "FAIL: [REQ_FRAME_COUNTER] ok_10 mismatch at cycle %0d in context '%0s'. Expected %b, got %b",
                       cycle_count, context, expected_ok_10, dut_ok_10);
            end
            if (dut_ok_16 !== expected_ok_16) begin
                $fatal(1, "FAIL: [REQ_FRAME_COUNTER] ok_16 mismatch at cycle %0d in context '%0s'. Expected %b, got %b",
                       cycle_count, context, expected_ok_16, dut_ok_16);
            end
            if (dut_ok_32 !== expected_ok_32) begin
                $fatal(1, "FAIL: [REQ_FRAME_COUNTER] ok_32 mismatch at cycle %0d in context '%0s'. Expected %b, got %b",
                       cycle_count, context, expected_ok_32, dut_ok_32);
            end
        end
    endtask

    // Main test sequence
    integer        cycle_count;
    integer        test_num;
    reg [4:0]      test_phy_addr;
    reg [4:0]      test_reg_addr;
    reg [15:0]     test_write_data;
    integer        i;

    initial begin
        // Initialize signals
        mdc           = 1'b0;
        reset         = 1'b0;
        dev_addr      = 5'b00001; // Default device address
        reg_din       = 16'hABCD;  // Default read data
        tb_mdio_drive = 1'b0;
        tb_mdio_val   = 1'b0;
        cycle_count   = 0;
        test_num      = 0;

        // Apply reset
        apply_reset();

        // Test 1: Counter disabled after reset (counter should be 0)
        test_num = test_num + 1;
        $display("Test %0d: Counter disabled after reset", test_num);
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        check_counter(5'd0, cycle_count, "after reset");
        check_flags(1'b0, 1'b0, 1'b0, 1'b0, cycle_count, "after reset");

        // Test 2: Counter enabled during write frame (matching address)
        test_num = test_num + 1;
        $display("Test %0d: Counter enabled during write frame", test_num);
        test_phy_addr   = dev_addr; // Matching address
        test_reg_addr   = 5'b00010;
        test_write_data = 16'h1234;

        // Start sending write frame bit by bit to check counter at each phase
        // PRE bit
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_drive = 1'b1;
        tb_mdio_val   = 1'b1; // PRE bit

        // ST bits (01)
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b0; // ST[1]
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b1; // ST[0]

        // OP bits (01 for write)
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b0; // OP[1]
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b1; // OP[0]

        // PHY address (5 bits) - matching dev_addr
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_phy_addr[4];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_phy_addr[3];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_phy_addr[2];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_phy_addr[1];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_phy_addr[0];

        // Check counter after PHY address (should be 10)
        check_counter(5'd10, cycle_count, "after PHY address");

        // REG address (5 bits)
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_reg_addr[4];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_reg_addr[3];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_reg_addr[2];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_reg_addr[1];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_reg_addr[0];

        // Check counter after REG address (should be 15)
        check_counter(5'd15, cycle_count, "after REG address");

        // TA bits (10 for write)
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b1; // TA[1]
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b0; // TA[0]

        // Check counter after TA (should be 17)
        check_counter(5'd17, cycle_count, "after TA");

        // Send first 15 data bits
        for (i = 15; i >= 1; i = i - 1) begin
            @(negedge mdc);
            cycle_count = cycle_count + 1;
            tb_mdio_val = test_write_data[i];
        end

        // Check counter after 15 data bits (should be 32, which wraps to 0)
        check_counter(5'd0, cycle_count, "after 15 data bits (should wrap to 0)");

        // Send last data bit
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_write_data[0];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_drive = 1'b0;

        // Counter should be 0 after frame completion
        check_counter(5'd0, cycle_count, "after frame completion");

        // Test 3: Counter during read operation
        test_num = test_num + 1;
        $display("Test %0d: Counter during read frame", test_num);
        apply_reset();
        cycle_count = 0;

        // Send read frame
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_drive = 1'b1;
        tb_mdio_val = 1'b1; // PRE

        // ST bits
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b0;
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b1;

        // OP bits (10 for read)
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b1;
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b0;

        // PHY address
        for (i = 4; i >= 0; i = i - 1) begin
            @(negedge mdc);
            cycle_count = cycle_count + 1;
            tb_mdio_val = test_phy_addr[i];
        end

        // REG address
        for (i = 4; i >= 0; i = i - 1) begin
            @(negedge mdc);
            cycle_count = cycle_count + 1;
            tb_mdio_val = test_reg_addr[i];
        end

        // TA bits - release bus for TA[1]
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_drive = 1'b0; // High-Z for TA[1]

        // Wait for TA[1] to be sampled
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        // TA[0] - slave should drive 0
        // Check counter after TA (should be 17)
        check_counter(5'd17, cycle_count, "after TA in read");

        // Wait for data bits (slave drives 16 bits)
        for (i = 0; i < 15; i = i + 1) begin
            @(negedge mdc);
            cycle_count = cycle_count + 1;
        end

        // After 15 data bits, counter should be 32 (which wraps to 0)
        check_counter(5'd0, cycle_count, "after 15 data bits in read");

        // Last data bit
        @(negedge mdc);
        cycle_count = cycle_count + 1;

        // Counter should be 0 after frame
        check_counter(5'd0, cycle_count, "after read frame completion");

        // Test 4: Counter disabled when address doesn't match
        test_num = test_num + 1;
        $display("Test %0d: Counter disabled on address mismatch", test_num);
        apply_reset();
        cycle_count = 0;

        // Send frame with non-matching address
        test_phy_addr = 5'b11111; // Different from dev_addr (00001)

        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_drive = 1'b1;
        tb_mdio_val = 1'b1; // PRE

        // ST bits
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b0;
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b1;

        // OP bits (01 for write)
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b0;
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b1;

        // PHY address (non-matching)
        for (i = 4; i >= 0; i = i - 1) begin
            @(negedge mdc);
            cycle_count = cycle_count + 1;
            tb_mdio_val = test_phy_addr[i];
        end

        // After PHY address, if mismatch, counter should stop or reset
        // The module should return to idle and counter should be 0
        // Wait a few cycles to ensure state machine returns to idle
        repeat(5) @(negedge mdc);
        cycle_count = cycle_count + 5;

        check_counter(5'd0, cycle_count, "after address mismatch");
        check_flags(1'b0, 1'b0, 1'b0, 1'b0, cycle_count, "after address mismatch");

        // Test 5: Phase completion flags at terminal counts
        test_num = test_num + 1;
        $display("Test %0d: Phase completion flags", test_num);
        apply_reset();
        cycle_count = 0;

        // Send a complete write frame and check flags at each terminal count
        test_phy_addr   = dev_addr;
        test_reg_addr   = 5'b00101;
        test_write_data = 16'hABCD;

        // PRE bit
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_drive = 1'b1;
        tb_mdio_val = 1'b1;

        // ST bits
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b0;
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b1;

        // OP bits
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b0;
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b1;

        // PHY address
        for (i = 4; i >= 0; i = i - 1) begin
            @(negedge mdc);
            cycle_count = cycle_count + 1;
            tb_mdio_val = test_phy_addr[i];
        end

        // Check ok_5 and ok_10 after PHY address (counter = 10)
        // At counter = 10, ok_10 should be asserted
        if (dut_ok_10 !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COUNTER] ok_10 not asserted at counter=10");
        end

        // REG address
        for (i = 4; i >= 0; i = i - 1) begin
            @(negedge mdc);
            cycle_count = cycle_count + 1;
            tb_mdio_val = test_reg_addr[i];
        end

        // Check ok_16 after REG address (counter = 15, ok_16 should be 0)
        if (dut_ok_16 !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_FRAME_COUNTER] ok_16 asserted too early at counter=15");
        end

        // TA bits
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b1;
        // After this bit, counter = 16, ok_16 should be 1
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        // Check ok_16 at counter=16
        if (dut_ok_16 !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COUNTER] ok_16 not asserted at counter=16");
        end
        tb_mdio_val = 1'b0;

        // Data bits (16 bits) - send 15 bits
        for (i = 15; i >= 1; i = i - 1) begin
            @(negedge mdc);
            cycle_count = cycle_count + 1;
            tb_mdio_val = test_write_data[i];
        end

        // After 15 data bits, counter should be 32 (wraps to 0)
        // ok_32 should be asserted
        if (dut_ok_32 !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COUNTER] ok_32 not asserted at counter=32 (wrapped to 0)");
        end

        // Send last data bit
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_write_data[0];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_drive = 1'b0;

        // Test 6: Counter reset on error condition (incomplete frame)
        test_num = test_num + 1;
        $display("Test %0d: Counter reset on error condition", test_num);
        apply_reset();
        cycle_count = 0;

        // Start a frame but then stop driving MDIO (simulate error)
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_drive = 1'b1;
        tb_mdio_val = 1'b1; // PRE

        // ST bits
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b0;
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b1;

        // OP bits
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b0;
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b1;

        // PHY address (matching) - only send 2 bits then stop
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_phy_addr[4];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_phy_addr[3];

        // Now stop driving (simulate error)
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_drive = 1'b0;

        // Wait for state machine to return to idle
        repeat(10) @(negedge mdc);
        cycle_count = cycle_count + 10;

        // Counter should be 0
        check_counter(5'd0, cycle_count, "after error condition");

        // Test 7: Counter behavior during consecutive frames
        test_num = test_num + 1;
        $display("Test %0d: Counter behavior during consecutive frames", test_num);
        apply_reset();
        cycle_count = 0;

        // Send first frame
        send_write_frame(dev_addr, 5'b00011, 16'h1111);
        cycle_count = cycle_count + 33; // 33 cycles for complete frame

        // Check counter is 0 after first frame
        check_counter(5'd0, cycle_count, "after first frame");

        // Wait a few cycles
        repeat(5) @(negedge mdc);
        cycle_count = cycle_count + 5;

        // Send second frame
        send_write_frame(dev_addr, 5'b00100, 16'h2222);
        cycle_count = cycle_count + 33;

        // Check counter is 0 after second frame
        check_counter(5'd0, cycle_count, "after second frame");

        // Test 8: Counter during read operation with data phase
        test_num = test_num + 1;
        $display("Test %0d: Counter during read data phase", test_num);
        apply_reset();
        cycle_count = 0;

        // Send read frame
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_drive = 1'b1;
        tb_mdio_val = 1'b1; // PRE

        // ST
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b0;
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b1;

        // OP (10 = read)
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b1;
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b0;

        // PHY address
        for (i = 4; i >= 0; i = i - 1) begin
            @(negedge mdc);
            cycle_count = cycle_count + 1;
            tb_mdio_val = test_phy_addr[i];
        end

        // REG address
        for (i = 4; i >= 0; i = i - 1) begin
            @(negedge mdc);
            cycle_count = cycle_count + 1;
            tb_mdio_val = test_reg_addr[i];
        end

        // TA - release bus
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_drive = 1'b0;

        // Wait for data phase (16 bits)
        // Check counter during data phase
        repeat(5) @(negedge mdc);
        cycle_count = cycle_count + 5;
        // Counter should be around 22 (17 + 5)
        if (dut_cnt_32 < 5'd17 || dut_cnt_32 > 5'd22) begin
            $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Counter not incrementing during read data phase. Got %0d",
                   dut_cnt_32);
        end

        // Wait for remaining data bits
        repeat(11) @(negedge mdc);
        cycle_count = cycle_count + 11;

        // Counter should be 0 after read frame
        check_counter(5'd0, cycle_count, "after read data phase");

        // Test 9: Verify ok_5 flag specifically
        test_num = test_num + 1;
        $display("Test %0d: Verify ok_5 flag", test_num);
        apply_reset();
        cycle_count = 0;

        // Send frame and check ok_5 at counter=5
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_drive = 1'b1;
        tb_mdio_val = 1'b1; // PRE (counter becomes 1)

        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b0; // ST[1] (counter=2)

        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b1; // ST[0] (counter=3)

        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b0; // OP[1] (counter=4)

        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b1; // OP[0] (counter=5)

        // Check ok_5 at counter=5
        if (dut_ok_5 !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COUNTER] ok_5 not asserted at counter=5");
        end

        // Continue frame to completion
        // PHY address
        for (i = 4; i >= 0; i = i - 1) begin
            @(negedge mdc);
            cycle_count = cycle_count + 1;
            tb_mdio_val = test_phy_addr[i];
        end

        // REG address
        for (i = 4; i >= 0; i = i - 1) begin
            @(negedge mdc);
            cycle_count = cycle_count + 1;
            tb_mdio_val = test_reg_addr[i];
        end

        // TA
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b1;
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b0;

        // Data (16 bits)
        for (i = 0; i < 16; i = i + 1) begin
            @(negedge mdc);
            cycle_count = cycle_count + 1;
            tb_mdio_val = 1'b0;
        end

        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_drive = 1'b0;

        // Test 10: Counter reset on reset during frame
        test_num = test_num + 1;
        $display("Test %0d: Counter reset on reset during frame", test_num);
        apply_reset();
        cycle_count = 0;

        // Start frame
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_drive = 1'b1;
        tb_mdio_val = 1'b1; // PRE

        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b0; // ST[1]

        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b1; // ST[0]

        // Apply reset in middle of frame
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        reset = 1'b1;
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        reset = 1'b0;

        // Check counter is 0 after reset
        check_counter(5'd0, cycle_count, "after reset during frame");

        // All tests passed
        $display("ALL TESTS PASSED");
        $display("PASS: [REQ_FRAME_COUNTER]");
        $finish;
    end

    // Monitor for unexpected counter behavior
    // Check that counter never exceeds 31 (5-bit counter)
    always @(posedge mdc) begin
        if (dut_cnt_32 > 5'd31) begin
            $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Counter exceeded maximum value of 31. Got %0d", dut_cnt_32);
        end
    end

endmodule
