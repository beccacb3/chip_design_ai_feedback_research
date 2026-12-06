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
    wire       mdio_in;
    wire       mdio_out;

    // Bidirectional MDIO handling
    assign mdio = tb_mdio_drive ? tb_mdio_val : 1'bz;
    assign mdio_in  = mdio;
    assign mdio_out = mdio;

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
    // These are used for verification only
    wire [4:0] dut_cnt_32;
    wire       dut_ok_5;
    wire       dut_ok_10;
    wire       dut_ok_16;
    wire       dut_ok_32;
    wire [16:0] dut_mdio_run;
    wire [4:0]  dut_phy_add;
    wire [4:0]  dut_reg_add;
    wire [15:0] dut_reg_out;
    wire [15:0] dut_reg_in;
    wire        dut_cd_oe;
    wire        dut_mdio_wait;
    wire        dut_en_phy_add;
    wire        dut_en_reg_add;
    wire        dut_en_data_out;
    wire        dut_en_data_in;
    wire        dut_shift_data_in;
    wire        dut_phy_add_ok;
    wire        dut_run_cnt_32;

    // Hierarchical access to internal signals
    assign dut_cnt_32      = dut.cnt_32;
    assign dut_ok_5        = dut.ok_5;
    assign dut_ok_10       = dut.ok_10;
    assign dut_ok_16       = dut.ok_16;
    assign dut_ok_32       = dut.ok_32;
    assign dut_mdio_run    = dut.mdio_run;
    assign dut_phy_add     = dut.phy_add;
    assign dut_reg_add     = dut.reg_add;
    assign dut_reg_out     = dut.reg_out;
    assign dut_reg_in      = dut.reg_in;
    assign dut_cd_oe       = dut.cd_oe;
    assign dut_mdio_wait   = dut.mdio_wait;
    assign dut_en_phy_add  = dut.en_phy_add;
    assign dut_en_reg_add  = dut.en_reg_add;
    assign dut_en_data_out = dut.en_data_out;
    assign dut_en_data_in  = dut.en_data_in;
    assign dut_shift_data_in = dut.shift_data_in;
    assign dut_phy_add_ok  = dut.phy_add_ok;
    assign dut_run_cnt_32  = dut.run_cnt_32;

    // Task to drive MDIO bits
    task drive_mdio_bits(input [31:0] data, input integer num_bits);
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

    // Task to send a complete MDIO frame
    // Format: 32 bits (PRE=1, ST=01, OP=10/01, PHYAD=5, REGAD=5, TA=2, DATA=16)
    // For write: OP=01, TA=10, then 16 data bits
    // For read:  OP=10, TA=Z0, then 16 data bits driven by slave
    task send_mdio_frame(
        input [4:0] phy_addr,
        input [4:0] reg_addr_val,
        input       is_read,
        input [15:0] write_data
    );
        reg [31:0] frame;
        begin
            // Build frame
            // Preamble (1 bit) = 1
            frame[31] = 1'b1;
            // Start of frame (2 bits) = 01
            frame[30] = 1'b0;
            frame[29] = 1'b1;
            // Operation code (2 bits): 10 = read, 01 = write
            if (is_read) begin
                frame[28] = 1'b1;
                frame[27] = 1'b0;
            end else begin
                frame[28] = 1'b0;
                frame[27] = 1'b1;
            end
            // PHY address (5 bits)
            frame[26:22] = phy_addr;
            // REG address (5 bits)
            frame[21:17] = reg_addr_val;
            // Turnaround (2 bits)
            if (is_read) begin
                frame[16] = 1'bz; // High-Z for first TA bit
                frame[15] = 1'b0; // Slave drives 0 for second TA bit
            end else begin
                frame[16] = 1'b1;
                frame[15] = 1'b0;
            end
            // Data (16 bits)
            frame[14:0] = write_data[15:1];
            // For write, we need to send all 16 data bits
            // frame[14:0] is 15 bits, we need one more bit
            // Actually frame is 32 bits: 31:0
            // Let's recalculate:
            // 31: PRE=1
            // 30:29: ST=01
            // 28:27: OP
            // 26:22: PHYAD
            // 21:17: REGAD
            // 16:15: TA
            // 14:0: DATA[15:1] (15 bits)
            // We're missing DATA[0]
            // So we need to send DATA[0] separately or adjust
            // Let's send 32 bits properly:
            // Bits: 31=PRE, 30:29=ST, 28:27=OP, 26:22=PHYAD, 21:17=REGAD, 16:15=TA, 14:0=DATA[15:1]
            // Then one more bit for DATA[0]
        end
    endtask

    // Task to send a complete write frame (all 32 bits + extra for data[0])
    task send_write_frame(
        input [4:0] phy_addr,
        input [4:0] reg_addr_val,
        input [15:0] write_data
    );
        reg [31:0] frame_bits;
        begin
            // Build the 32-bit frame
            frame_bits[31]   = 1'b1;  // PRE
            frame_bits[30]   = 1'b0;  // ST[1]
            frame_bits[29]   = 1'b1;  // ST[0]
            frame_bits[28]   = 1'b0;  // OP[1] (write = 01)
            frame_bits[27]   = 1'b1;  // OP[0]
            frame_bits[26:22] = phy_addr;
            frame_bits[21:17] = reg_addr_val;
            frame_bits[16]   = 1'b1;  // TA[1]
            frame_bits[15]   = 1'b0;  // TA[0]
            frame_bits[14:0] = write_data[15:1];

            // Send 32 bits
            drive_mdio_bits(frame_bits, 32);

            // Send the final data bit (DATA[0])
            @(negedge mdc);
            tb_mdio_drive = 1'b1;
            tb_mdio_val   = write_data[0];
            @(negedge mdc);
            tb_mdio_drive = 1'b0;
        end
    endtask

    // Task to send a read frame (first 32 bits, then slave responds)
    task send_read_frame(
        input [4:0] phy_addr,
        input [4:0] reg_addr_val
    );
        reg [31:0] frame_bits;
        begin
            // Build the 32-bit frame
            frame_bits[31]   = 1'b1;  // PRE
            frame_bits[30]   = 1'b0;  // ST[1]
            frame_bits[29]   = 1'b1;  // ST[0]
            frame_bits[28]   = 1'b1;  // OP[1] (read = 10)
            frame_bits[27]   = 1'b0;  // OP[0]
            frame_bits[26:22] = phy_addr;
            frame_bits[21:17] = reg_addr_val;
            frame_bits[16]   = 1'bz;  // TA[1] - high impedance
            frame_bits[15]   = 1'b0;  // TA[0] - slave drives 0
            frame_bits[14:0] = 15'b0; // Don't care for read

            // Send 32 bits (TA[1] will be Z, TA[0] will be driven by slave)
            // We need to handle the bidirectional nature
            // Send bits 31 down to 17 (15 bits)
            drive_mdio_bits(frame_bits[31:17], 15);

            // For TA bits, we need special handling
            // TA[1]: master drives high-Z, slave should not drive yet
            @(negedge mdc);
            tb_mdio_drive = 1'b0; // Release bus
            @(negedge mdc); // Wait one clock for TA[1]

            // TA[0]: slave should drive 0
            @(negedge mdc); // Sample TA[0]
            // After TA, slave will drive 16 data bits
            // We need to wait for 16 more clocks
            repeat(16) @(negedge mdc);
        end
    endtask

    // Task to apply reset
    task apply_reset();
        begin
            @(negedge mdc);
            reset = 1'b1;
            @(negedge mdc);
            reset = 1'b0;
            @(negedge mdc);
        end
    endtask

    // Task to check counter value
    task check_counter(
        input [4:0] expected_value,
        input [31:0] cycle_count,
        input string context
    );
        begin
            if (dut_cnt_32 !== expected_value) begin
                $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Counter mismatch at cycle %0d in context '%s'. Expected %0d, got %0d",
                       cycle_count, context, expected_value, dut_cnt_32);
            end
        end
    endtask

    // Task to check flag values
    task check_flags(
        input expected_ok_5,
        input expected_ok_10,
        input expected_ok_16,
        input expected_ok_32,
        input [31:0] cycle_count,
        input string context
    );
        begin
            if (dut_ok_5 !== expected_ok_5) begin
                $fatal(1, "FAIL: [REQ_FRAME_COUNTER] ok_5 mismatch at cycle %0d in context '%s'. Expected %b, got %b",
                       cycle_count, context, expected_ok_5, dut_ok_5);
            end
            if (dut_ok_10 !== expected_ok_10) begin
                $fatal(1, "FAIL: [REQ_FRAME_COUNTER] ok_10 mismatch at cycle %0d in context '%s'. Expected %b, got %b",
                       cycle_count, context, expected_ok_10, dut_ok_10);
            end
            if (dut_ok_16 !== expected_ok_16) begin
                $fatal(1, "FAIL: [REQ_FRAME_COUNTER] ok_16 mismatch at cycle %0d in context '%s'. Expected %b, got %b",
                       cycle_count, context, expected_ok_16, dut_ok_16);
            end
            if (dut_ok_32 !== expected_ok_32) begin
                $fatal(1, "FAIL: [REQ_FRAME_COUNTER] ok_32 mismatch at cycle %0d in context '%s'. Expected %b, got %b",
                       cycle_count, context, expected_ok_32, dut_ok_32);
            end
        end
    endtask

    // Task to wait for specific counter value
    task wait_for_counter(
        input [4:0] target_value,
        input integer timeout_cycles
    );
        integer count;
        begin
            count = 0;
            while (dut_cnt_32 !== target_value && count < timeout_cycles) begin
                @(negedge mdc);
                count = count + 1;
            end
            if (count >= timeout_cycles) begin
                $fatal(1, "FAIL: [REQ_FRAME_COUNTER] Timeout waiting for counter to reach %0d", target_value);
            end
        end
    endtask

    // Main test sequence
    integer cycle_count;
    integer test_num;
    reg [4:0]  test_phy_addr;
    reg [4:0]  test_reg_addr;
    reg [15:0] test_write_data;
    reg [15:0] test_read_data;

    initial begin
        // Initialize signals
        mdc = 1'b0;
        reset = 1'b0;
        dev_addr = 5'b00001; // Default device address
        reg_din = 16'hABCD;  // Default read data
        tb_mdio_drive = 1'b0;
        tb_mdio_val = 1'b0;
        cycle_count = 0;
        test_num = 0;

        // Apply reset
        apply_reset();

        // Test 1: Counter disabled after reset (counter should be 0)
        test_num = test_num + 1;
        $display("Test %0d: Counter disabled after reset", test_num);
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        check_counter(5'd0, cycle_count, "after reset");
        check_flags(1'b0, 1'b0, 1'b0, 1'b0, cycle_count, "after reset");

        // Test 2: Counter enabled during frame (write operation, matching address)
        test_num = test_num + 1;
        $display("Test %0d: Counter enabled during write frame", test_num);
        test_phy_addr = dev_addr; // Matching address
        test_reg_addr = 5'b00010;
        test_write_data = 16'h1234;

        // Start sending write frame
        // First bit (PRE=1) at negedge mdc
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_drive = 1'b1;
        tb_mdio_val = 1'b1; // PRE bit

        // After PRE bit, counter should start incrementing
        // Let's trace through the frame and check counter at key points

        // Send ST bits (01)
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b0; // ST[1]
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b1; // ST[0]

        // Send OP bits (01 for write)
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b0; // OP[1]
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b1; // OP[0]

        // Send PHY address (5 bits) - matching dev_addr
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

        // Check counter after PHY address (should be around 10)
        // After PRE(1) + ST(2) + OP(2) + PHYAD(5) = 10 bits
        check_counter(5'd10, cycle_count, "after PHY address");

        // Send REG address (5 bits)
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

        // Send TA bits (10 for write)
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b1; // TA[1]
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b0; // TA[0]

        // Check counter after TA (should be 17)
        check_counter(5'd17, cycle_count, "after TA");

        // Send first 15 data bits
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_write_data[15];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_write_data[14];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_write_data[13];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_write_data[12];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_write_data[11];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_write_data[10];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_write_data[9];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_write_data[8];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_write_data[7];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_write_data[6];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_write_data[5];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_write_data[4];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_write_data[3];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_write_data[2];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_write_data[1];

        // Check counter after 15 data bits (should be 32)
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

        // REG address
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
        // Counter should continue incrementing
        repeat(15) begin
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

        // Send a complete write frame and check flags at each terminal count
        test_phy_addr = dev_addr;
        test_reg_addr = 5'b00101;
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

        // Check ok_5 and ok_10 after PHY address (counter = 10)
        // ok_5 should be 1 when counter == 5, ok_10 when counter == 10
        // At counter = 10, ok_5 should be 0 (unless it's a pulse)
        // We'll check at the exact counts
        // Since we're at counter=10, let's verify ok_10
        if (dut_ok_10 !== 1'b1) begin
            $fatal(1, "FAIL: [REQ_FRAME_COUNTER] ok_10 not asserted at counter=10");
        end

        // REG address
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

        // Check ok_16 after REG address (counter = 15, but ok_16 should be at 16)
        // We're at 15 now, ok_16 should be 0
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

        // Data bits (16 bits)
        // Send 15 bits
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_write_data[15];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_write_data[14];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_write_data[13];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_write_data[12];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_write_data[11];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_write_data[10];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_write_data[9];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_write_data[8];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_write_data[7];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_write_data[6];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_write_data[5];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_write_data[4];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_write_data[3];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_write_data[2];
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = test_write_data[1];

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

        // PHY address (matching)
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

        // REG address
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

        // REG address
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

        // TA
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b1;
        @(negedge mdc);
        cycle_count = cycle_count + 1;
        tb_mdio_val = 1'b0;

        // Data (16 bits)
        repeat(16) begin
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
