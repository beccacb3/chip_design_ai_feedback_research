`timescale 1ns / 1ps

module tb_CRC_7;
    // DUT signals
    reg        BITVAL;
    reg        Enable;
    reg        CLK;
    reg        RST;
    wire [6:0] CRC;

    // Testbench variables
    reg [6:0]  expected_crc;
    reg        inv_expected;
    integer    i;

    // Instantiate DUT
    CRC_7 dut (
        .BITVAL (BITVAL),
        .Enable (Enable),
        .CLK    (CLK),
        .RST    (RST),
        .CRC    (CRC)
    );

    // Clock generation: 10ns period
    always #5 CLK = ~CLK;

    // Task to assert reset asynchronously and verify immediate effect
    // Disables Enable before releasing reset to prevent spurious CRC computation
    task automatic assert_reset_async();
        begin
            // Assert reset
            RST = 1;
            #1;
            // Verify immediate asynchronous clear
            if (CRC !== 7'h00) begin
                $fatal(1, "[REQ_ASYNC_RESET] FAIL: Asynchronous reset did not clear CRC immediately. Got %h", CRC);
            end
            expected_crc = 7'h00;

            // Disable Enable and clear BITVAL before releasing reset
            // to prevent any computation on the first clock edge after reset release
            Enable = 0;
            BITVAL = 0;

            // Hold reset through posedge to ensure DUT samples RST=1
            @(posedge CLK);
            // Release reset away from clock edge
            @(negedge CLK);
            RST = 0;
            // Wait for next posedge and sample
            @(posedge CLK);
            #1;
            // Verify CRC remains zero after reset release
            if (CRC !== 7'h00) begin
                $fatal(1, "[REQ_ASYNC_RESET] FAIL: CRC not zero after reset release. Got %h", CRC);
            end
            expected_crc = 7'h00;
        end
    endtask

    // Task to perform a clean reset and synchronize expected state
    task automatic do_reset();
        begin
            RST    = 1;
            Enable = 0;
            BITVAL = 0;
            expected_crc = 7'h00;
            // Hold reset through a full clock cycle
            @(posedge CLK);
            // Release reset away from clock edge
            @(negedge CLK);
            RST = 0;
            // Wait for next posedge and sample
            @(posedge CLK);
            #1;
            // Verify reset cleared the DUT
            if (CRC !== 7'h00) begin
                $fatal(1, "[REQ_ASYNC_RESET] FAIL: After reset release, CRC not zero. Got %h", CRC);
            end
            expected_crc = 7'h00;
        end
    endtask

    // Task to apply a single bit with enable and check result
    task automatic apply_bit(input bit val, input bit en);
        reg [6:0] local_saved;
        begin
            // Drive stimulus away from posedge
            @(negedge CLK);
            BITVAL = val;
            Enable = en;

            // Save current expected CRC before DUT updates
            local_saved = expected_crc;

            // Compute expected feedback
            inv_expected = val ^ local_saved[6];

            // Compute expected next CRC if enabled and not in reset
            if (en && !RST) begin
                // RTL update order (non-blocking assignments evaluated with old values):
                // CRC[6] <= inv;
                // CRC[5] <= CRC[6];
                // CRC[4] <= CRC[5];
                // CRC[3] <= CRC[2] ^ inv;
                // CRC[2] <= CRC[1];
                // CRC[1] <= CRC[0];
                // CRC[0] <= inv;
                expected_crc[6] = inv_expected;
                expected_crc[5] = local_saved[6];
                expected_crc[4] = local_saved[5];
                expected_crc[3] = local_saved[2] ^ inv_expected;
                expected_crc[2] = local_saved[1];
                expected_crc[1] = local_saved[0];
                expected_crc[0] = inv_expected;
            end

            // Wait for DUT to sample and update
            @(posedge CLK);
            #1;

            // Check result
            if (CRC !== expected_crc) begin
                $fatal(1, "FAIL: After applying BITVAL=%b Enable=%b, CRC expected %h, got %h",
                       val, en, expected_crc, CRC);
            end
        end
    endtask

    // Task to apply a bit without checking (for setup sequences)
    task automatic apply_bit_setup(input bit val, input bit en);
        reg [6:0] local_saved;
        begin
            @(negedge CLK);
            BITVAL = val;
            Enable = en;

            local_saved = expected_crc;
            inv_expected = val ^ local_saved[6];

            if (en && !RST) begin
                expected_crc[6] = inv_expected;
                expected_crc[5] = local_saved[6];
                expected_crc[4] = local_saved[5];
                expected_crc[3] = local_saved[2] ^ inv_expected;
                expected_crc[2] = local_saved[1];
                expected_crc[1] = local_saved[0];
                expected_crc[0] = inv_expected;
            end

            @(posedge CLK);
            #1;
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize all signals
        CLK    = 0;
        RST    = 1;
        Enable = 0;
        BITVAL = 0;
        expected_crc = 7'h00;

        // Wait for initial reset to settle through at least one posedge
        repeat(2) @(posedge CLK);
        #1;

        // Release initial reset cleanly
        @(negedge CLK);
        RST = 0;
        @(posedge CLK);
        #1;
        if (CRC !== 7'h00) begin
            $fatal(1, "[REQ_ASYNC_RESET] FAIL: CRC not zero after initial reset release. Got %h", CRC);
        end
        expected_crc = 7'h00;

        // ============================================
        // [REQ_ASYNC_RESET] Tests
        // ============================================
        $display("Running [REQ_ASYNC_RESET] tests...");

        // Test 1: Reset asserted clears CRC immediately (asynchronous)
        // First, get a non-zero CRC by applying some bits
        apply_bit_setup(1'b1, 1'b1);
        apply_bit_setup(1'b1, 1'b1);

        // Now assert reset asynchronously and check immediate effect
        assert_reset_async();

        // Test 2: Reset asserted with enable high
        // Build non-zero CRC, then set Enable=1 before reset
        apply_bit_setup(1'b1, 1'b1);
        apply_bit_setup(1'b0, 1'b1);
        Enable = 1;
        assert_reset_async();

        // Test 3: Reset asserted with BITVAL=1 driven
        // Build non-zero CRC, set BITVAL=1 and Enable=1 before reset
        apply_bit_setup(1'b1, 1'b1);
        BITVAL = 1;
        Enable = 1;
        @(negedge CLK);
        assert_reset_async();

        // ============================================
        // [REQ_ENABLE_GATING] Tests
        // ============================================
        $display("Running [REQ_ENABLE_GATING] tests...");

        // Start from clean reset state
        do_reset();

        // Test 1: Disabled with BITVAL=0
        @(negedge CLK);
        Enable = 0;
        BITVAL = 0;
        @(posedge CLK);
        #1;
        if (CRC !== expected_crc) begin
            $fatal(1, "[REQ_ENABLE_GATING] FAIL: CRC changed when disabled (BITVAL=0). Expected %h, got %h",
                   expected_crc, CRC);
        end

        // Test 2: Disabled with BITVAL=1
        @(negedge CLK);
        Enable = 0;
        BITVAL = 1;
        @(posedge CLK);
        #1;
        if (CRC !== expected_crc) begin
            $fatal(1, "[REQ_ENABLE_GATING] FAIL: CRC changed when disabled (BITVAL=1). Expected %h, got %h",
                   expected_crc, CRC);
        end

        // Test 3: Disabled with non-zero CRC
        // First, enable and shift in some bits to get non-zero CRC
        apply_bit(1'b1, 1'b1);
        apply_bit(1'b0, 1'b1);
        // Now disable and apply BITVAL=0
        @(negedge CLK);
        Enable = 0;
        BITVAL = 0;
        @(posedge CLK);
        #1;
        if (CRC !== expected_crc) begin
            $fatal(1, "[REQ_ENABLE_GATING] FAIL: CRC changed when disabled with non-zero CRC. Expected %h, got %h",
                   expected_crc, CRC);
        end

        // ============================================
        // [REQ_FEEDBACK_COMPUTATION] Tests
        // ============================================
        $display("Running [REQ_FEEDBACK_COMPUTATION] tests...");

        do_reset();

        // Test 1: MSB=0, BITVAL=0 => inv=0
        apply_bit(1'b0, 1'b1);
        if (CRC !== 7'h00) begin
            $fatal(1, "[REQ_FEEDBACK_COMPUTATION] FAIL: MSB=0, BITVAL=0 case. Expected 0, got %h", CRC);
        end

        // Test 2: MSB=0, BITVAL=1 => inv=1
        apply_bit(1'b1, 1'b1);
        // Expected: inv=1, CRC = {1, 0, 0, 0^1, 0, 0, 1} = 7'b1000101 = 0x45
        if (CRC !== 7'h45) begin
            $fatal(1, "[REQ_FEEDBACK_COMPUTATION] FAIL: MSB=0, BITVAL=1 case. Expected 0x45, got %h", CRC);
        end

        // Test 3: MSB=1, BITVAL=0 => inv=1
        apply_bit(1'b0, 1'b1);
        // Previous CRC=0x45 (1000101), MSB=1, BITVAL=0 => inv=1
        // CRC[6]=1, CRC[5]=1, CRC[4]=0, CRC[3]=0^1=1, CRC[2]=0, CRC[1]=1, CRC[0]=1
        // = 7'b1101011 = 0x6B
        if (CRC !== 7'h6B) begin
            $fatal(1, "[REQ_FEEDBACK_COMPUTATION] FAIL: MSB=1, BITVAL=0 case. Expected 0x6B, got %h", CRC);
        end

        // Test 4: MSB=1, BITVAL=1 => inv=0
        apply_bit(1'b1, 1'b1);
        // Previous CRC=0x6B (1101011), MSB=1, BITVAL=1 => inv=0
        // CRC[6]=0, CRC[5]=1, CRC[4]=1, CRC[3]=0^0=0, CRC[2]=0, CRC[1]=1, CRC[0]=0
        // = 7'b0110010 = 0x32
        if (CRC !== 7'h32) begin
            $fatal(1, "[REQ_FEEDBACK_COMPUTATION] FAIL: MSB=1, BITVAL=1 case. Expected 0x32, got %h", CRC);
        end

        // ============================================
        // [REQ_SHIFT_OPERATION] Tests
        // ============================================
        $display("Running [REQ_SHIFT_OPERATION] tests...");

        do_reset();

        // Test 1: Enabled shift with BITVAL=0 from zero state
        apply_bit(1'b0, 1'b1);
        if (CRC !== 7'h00) begin
            $fatal(1, "[REQ_SHIFT_OPERATION] FAIL: Shift with BITVAL=0 from 0. Expected 0, got %h", CRC);
        end

        // Test 2: Enabled shift with BITVAL=1 from zero state
        apply_bit(1'b1, 1'b1);
        if (CRC !== 7'h45) begin
            $fatal(1, "[REQ_SHIFT_OPERATION] FAIL: Shift with BITVAL=1 from 0. Expected 0x45, got %h", CRC);
        end

        // Test 3: Enabled shift with CRC MSB set
        apply_bit(1'b0, 1'b1);
        if (CRC !== 7'h6B) begin
            $fatal(1, "[REQ_SHIFT_OPERATION] FAIL: Shift with MSB=1, BITVAL=0. Expected 0x6B, got %h", CRC);
        end

        // ============================================
        // [REQ_XOR_FEEDBACK_UPDATE] Tests
        // ============================================
        $display("Running [REQ_XOR_FEEDBACK_UPDATE] tests...");

        do_reset();

        // Test 1: Enabled feedback zero (inv=0)
        apply_bit(1'b0, 1'b1);
        if (CRC !== 7'h00) begin
            $fatal(1, "[REQ_XOR_FEEDBACK_UPDATE] FAIL: Feedback zero case. Expected 0, got %h", CRC);
        end

        // Test 2: Enabled feedback one (inv=1)
        apply_bit(1'b1, 1'b1);
        if (CRC !== 7'h45) begin
            $fatal(1, "[REQ_XOR_FEEDBACK_UPDATE] FAIL: Feedback one case. Expected 0x45, got %h", CRC);
        end

        // Test 3: Enabled feedback one from MSB (inv=1 from MSB=1, BITVAL=0)
        apply_bit(1'b0, 1'b1);
        if (CRC !== 7'h6B) begin
            $fatal(1, "[REQ_XOR_FEEDBACK_UPDATE] FAIL: Feedback one from MSB case. Expected 0x6B, got %h", CRC);
        end

        // Test 4: Enabled feedback zero from both one (inv=0 from MSB=1, BITVAL=1)
        apply_bit(1'b1, 1'b1);
        if (CRC !== 7'h32) begin
            $fatal(1, "[REQ_XOR_FEEDBACK_UPDATE] FAIL: Feedback zero from both one case. Expected 0x32, got %h", CRC);
        end

        // ============================================
        // Additional comprehensive test: Long sequence
        // ============================================
        $display("Running comprehensive sequence test...");
        do_reset();

        // Apply a known sequence: alternating 1,0 pattern (8 bits total)
        for (i = 0; i < 4; i = i + 1) begin
            apply_bit(1'b1, 1'b1);
            apply_bit(1'b0, 1'b1);
        end

        // ============================================
        // Test enable toggling during sequence
        // ============================================
        $display("Running enable toggling test...");
        do_reset();

        // Apply bit with enable=1
        apply_bit(1'b1, 1'b1);
        // Now disable and apply several bits (CRC should not change)
        apply_bit(1'b0, 1'b0);
        apply_bit(1'b1, 1'b0);
        apply_bit(1'b0, 1'b0);
        // Re-enable and apply bit
        apply_bit(1'b1, 1'b1);

        // ============================================
        // Test reset during operation
        // ============================================
        $display("Running reset during operation test...");
        do_reset();

        // Apply some bits to build up CRC
        apply_bit(1'b1, 1'b1);
        apply_bit(1'b0, 1'b1);
        apply_bit(1'b1, 1'b1);

        // Assert reset asynchronously and verify
        assert_reset_async();

        // ============================================
        // All tests passed
        // ============================================
        $display("ALL TESTS PASSED");
        $finish;
    end

endmodule
