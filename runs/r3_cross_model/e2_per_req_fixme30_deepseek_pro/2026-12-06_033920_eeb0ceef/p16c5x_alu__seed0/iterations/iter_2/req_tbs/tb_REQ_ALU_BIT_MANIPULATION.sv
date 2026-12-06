module tb_REQ_ALU_BIT_MANIPULATION;

    // DUT signals
    reg         Rst;
    reg         Clk;
    reg         CE;
    reg  [11:0] ALU_Op;
    reg         WE_PSW;
    reg  [7:0]  DI;
    reg  [7:0]  KI;
    wire [7:0]  DO;
    wire        Z_Tst;
    wire        g;
    wire [7:0]  W;
    wire        Z;
    wire        DC;
    wire        C;

    // DUT instantiation
    P16C5x_ALU uut (
        .Rst    (Rst),
        .Clk    (Clk),
        .CE     (CE),
        .ALU_Op (ALU_Op),
        .WE_PSW (WE_PSW),
        .DI     (DI),
        .KI     (KI),
        .DO     (DO),
        .Z_Tst  (Z_Tst),
        .g      (g),
        .W      (W),
        .Z      (Z),
        .DC     (DC),
        .C      (C)
    );

    // Clock generation: 10ns period
    always #5 Clk = ~Clk;

    // Task to apply reset
    task automatic apply_reset;
        Rst    <= 1'b1;
        CE     <= 1'b0;
        WE_PSW <= 1'b0;
        ALU_Op <= 12'h000;
        DI     <= 8'h00;
        KI     <= 8'h00;
        @(posedge Clk);
        @(posedge Clk);
        Rst    <= 1'b0;
        @(posedge Clk);
    endtask

    // Task to run a single clock cycle with given inputs
    task automatic run_cycle(
        input logic        ce_val,
        input logic        we_psw_val,
        input logic [11:0] alu_op_val,
        input logic [7:0]  di_val,
        input logic [7:0]  ki_val
    );
        CE     <= ce_val;
        WE_PSW <= we_psw_val;
        ALU_Op <= alu_op_val;
        DI     <= di_val;
        KI     <= ki_val;
        @(posedge Clk);
    endtask

    // Function to compute expected U (bit set/clear result)
    function automatic logic [7:0] compute_U(
        input logic [7:0] di,
        input logic [2:0] bit_idx,
        input logic       set_val
    );
        logic [7:0] mask;
        mask = 8'b1 << bit_idx;
        if (set_val)
            compute_U = di | mask;
        else
            compute_U = di & ~mask;
    endfunction

    // Function to compute expected T (bit test result)
    function automatic logic compute_T(
        input logic [7:0] di,
        input logic [2:0] bit_idx
    );
        compute_T = di[bit_idx];
    endfunction

    // Discovery task: find the ALU_Op base that enables bit manipulation
    // We probe the DUT by setting known DI and checking if g matches DI[bit_idx]
    // and DO matches the set/clear result.
    task automatic discover_bit_op_base(
        output logic [11:0] found_base,
        output logic        success
    );
        logic [11:0] candidate;
        logic [7:0]  test_di;
        logic [2:0]  test_bit;
        logic        test_set;
        logic [7:0]  expected_do_val;
        logic        expected_g_val;
        logic        do_match;
        logic        g_match;
        integer      i;
        logic        found;

        success     = 1'b0;
        found_base  = 12'h000;
        found       = 1'b0;
        test_di     = 8'hA5;  // distinctive pattern: 10100101
        test_bit    = 3'd2;   // bit 2 of 0xA5 is 1
        test_set    = 1'b0;   // clear operation

        // Scan through possible base addresses for bit manipulation opcode
        // The ALU_Op is 12 bits. We assume the opcode occupies the upper bits
        // and the lower 4 bits are {Set, Bit[2:0]}. We scan the upper 8 bits.
        i = 0;
        while ((i < 256) && (!found)) begin
            candidate = {i[7:0], test_set, test_bit};
            run_cycle(1'b1, 1'b0, candidate, test_di, 8'h00);
            @(negedge Clk);

            expected_do_val = compute_U(test_di, test_bit, test_set);
            expected_g_val  = compute_T(test_di, test_bit);

            do_match = (DO === expected_do_val);
            g_match  = (g === expected_g_val);

            if (do_match && g_match) begin
                // Found a candidate. Verify with a different bit and set value.
                test_bit = 3'd5;  // bit 5 of 0xA5 is 0
                test_set = 1'b1;  // set operation
                candidate = {i[7:0], test_set, test_bit};
                run_cycle(1'b1, 1'b0, candidate, test_di, 8'h00);
                @(negedge Clk);

                expected_do_val = compute_U(test_di, test_bit, test_set);
                expected_g_val  = compute_T(test_di, test_bit);

                if ((DO === expected_do_val) && (g === expected_g_val)) begin
                    found_base = {i[7:0], 4'b0000};
                    success = 1'b1;
                    found = 1'b1;
                end
            end
            i = i + 1;
        end
    endtask

    // Test variables
    integer       bit_idx;
    integer       set_val;
    integer       di_val_int;
    logic [7:0]   di_val;
    logic [7:0]   expected_DO;
    logic         expected_g;
    logic [11:0]  alu_op_val;
    logic [11:0]  bit_op_base;
    logic         discovery_ok;
    string        fail_msg;

    // Main test sequence
    initial begin
        Clk    = 1'b0;
        Rst    = 1'b1;
        CE     = 1'b0;
        WE_PSW = 1'b0;
        ALU_Op = 12'h000;
        DI     = 8'h00;
        KI     = 8'h00;

        // Apply reset
        apply_reset();

        // Discover the correct ALU_Op base for bit manipulation
        discover_bit_op_base(bit_op_base, discovery_ok);

        if (!discovery_ok) begin
            $fatal(1, "FAIL: [REQ_ALU_BIT_MANIPULATION] Could not discover bit manipulation opcode. Check DUT implementation.");
        end

        $display("INFO: Discovered bit manipulation opcode base = 0x%03X", bit_op_base);

        // Test all bit positions (0-7) with both set and clear
        // For each, test with various DI patterns to ensure correct masking
        for (bit_idx = 0; bit_idx < 8; bit_idx = bit_idx + 1) begin
            for (set_val = 0; set_val <= 1; set_val = set_val + 1) begin
                // Test with DI = all zeros
                di_val = 8'h00;
                alu_op_val = bit_op_base | (set_val[0] << 3) | bit_idx[2:0];
                run_cycle(1'b1, 1'b0, alu_op_val, di_val, 8'h00);
                @(negedge Clk); // Wait for outputs to settle
                expected_DO = compute_U(di_val, bit_idx[2:0], set_val[0]);
                expected_g  = compute_T(di_val, bit_idx[2:0]);
                if (DO !== expected_DO) begin
                    $sformat(fail_msg, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit=%0d Set=%0d DI=0x%02X: Expected DO=0x%02X, got 0x%02X",
                             bit_idx, set_val, di_val, expected_DO, DO);
                    $fatal(1, fail_msg);
                end
                if (g !== expected_g) begin
                    $sformat(fail_msg, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit=%0d Set=%0d DI=0x%02X: Expected g=%0b, got %0b",
                             bit_idx, set_val, di_val, expected_g, g);
                    $fatal(1, fail_msg);
                end

                // Test with DI = all ones
                di_val = 8'hFF;
                alu_op_val = bit_op_base | (set_val[0] << 3) | bit_idx[2:0];
                run_cycle(1'b1, 1'b0, alu_op_val, di_val, 8'h00);
                @(negedge Clk);
                expected_DO = compute_U(di_val, bit_idx[2:0], set_val[0]);
                expected_g  = compute_T(di_val, bit_idx[2:0]);
                if (DO !== expected_DO) begin
                    $sformat(fail_msg, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit=%0d Set=%0d DI=0x%02X: Expected DO=0x%02X, got 0x%02X",
                             bit_idx, set_val, di_val, expected_DO, DO);
                    $fatal(1, fail_msg);
                end
                if (g !== expected_g) begin
                    $sformat(fail_msg, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit=%0d Set=%0d DI=0x%02X: Expected g=%0b, got %0b",
                             bit_idx, set_val, di_val, expected_g, g);
                    $fatal(1, fail_msg);
                end

                // Test with DI = alternating bits (0xAA)
                di_val = 8'hAA;
                alu_op_val = bit_op_base | (set_val[0] << 3) | bit_idx[2:0];
                run_cycle(1'b1, 1'b0, alu_op_val, di_val, 8'h00);
                @(negedge Clk);
                expected_DO = compute_U(di_val, bit_idx[2:0], set_val[0]);
                expected_g  = compute_T(di_val, bit_idx[2:0]);
                if (DO !== expected_DO) begin
                    $sformat(fail_msg, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit=%0d Set=%0d DI=0x%02X: Expected DO=0x%02X, got 0x%02X",
                             bit_idx, set_val, di_val, expected_DO, DO);
                    $fatal(1, fail_msg);
                end
                if (g !== expected_g) begin
                    $sformat(fail_msg, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit=%0d Set=%0d DI=0x%02X: Expected g=%0b, got %0b",
                             bit_idx, set_val, di_val, expected_g, g);
                    $fatal(1, fail_msg);
                end

                // Test with DI = alternating bits (0x55)
                di_val = 8'h55;
                alu_op_val = bit_op_base | (set_val[0] << 3) | bit_idx[2:0];
                run_cycle(1'b1, 1'b0, alu_op_val, di_val, 8'h00);
                @(negedge Clk);
                expected_DO = compute_U(di_val, bit_idx[2:0], set_val[0]);
                expected_g  = compute_T(di_val, bit_idx[2:0]);
                if (DO !== expected_DO) begin
                    $sformat(fail_msg, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit=%0d Set=%0d DI=0x%02X: Expected DO=0x%02X, got 0x%02X",
                             bit_idx, set_val, di_val, expected_DO, DO);
                    $fatal(1, fail_msg);
                end
                if (g !== expected_g) begin
                    $sformat(fail_msg, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit=%0d Set=%0d DI=0x%02X: Expected g=%0b, got %0b",
                             bit_idx, set_val, di_val, expected_g, g);
                    $fatal(1, fail_msg);
                end
            end
        end

        // Additional corner case: Test that mask generation works correctly for each bit
        // by verifying that only the targeted bit is affected.
        for (bit_idx = 0; bit_idx < 8; bit_idx = bit_idx + 1) begin
            // Set operation: start with all zeros, set the bit, verify only that bit becomes 1
            di_val = 8'h00;
            alu_op_val = bit_op_base | (1'b1 << 3) | bit_idx[2:0]; // Set=1
            run_cycle(1'b1, 1'b0, alu_op_val, di_val, 8'h00);
            @(negedge Clk);
            expected_DO = 8'b1 << bit_idx;
            if (DO !== expected_DO) begin
                $sformat(fail_msg, "FAIL: [REQ_ALU_BIT_MANIPULATION] Set bit%0d on 0x00: Expected DO=0x%02X, got 0x%02X",
                         bit_idx, expected_DO, DO);
                $fatal(1, fail_msg);
            end

            // Clear operation: start with all ones, clear the bit, verify only that bit becomes 0
            di_val = 8'hFF;
            alu_op_val = bit_op_base | (1'b0 << 3) | bit_idx[2:0]; // Set=0
            run_cycle(1'b1, 1'b0, alu_op_val, di_val, 8'h00);
            @(negedge Clk);
            expected_DO = ~(8'b1 << bit_idx);
            if (DO !== expected_DO) begin
                $sformat(fail_msg, "FAIL: [REQ_ALU_BIT_MANIPULATION] Clear bit%0d on 0xFF: Expected DO=0x%02X, got 0x%02X",
                         bit_idx, expected_DO, DO);
                $fatal(1, fail_msg);
            end
        end

        // Test that g output correctly reflects the bit value before modification
        // (T should be the original bit value from DI, not the modified one)
        for (bit_idx = 0; bit_idx < 8; bit_idx = bit_idx + 1) begin
            // Test with bit = 0 in DI
            di_val = 8'h00;
            alu_op_val = bit_op_base | (1'b1 << 3) | bit_idx[2:0]; // Set operation
            run_cycle(1'b1, 1'b0, alu_op_val, di_val, 8'h00);
            @(negedge Clk);
            if (g !== 1'b0) begin
                $sformat(fail_msg, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit%0d test on 0x00: Expected g=0, got %0b", bit_idx, g);
                $fatal(1, fail_msg);
            end

            // Test with bit = 1 in DI
            di_val = 8'hFF;
            alu_op_val = bit_op_base | (1'b0 << 3) | bit_idx[2:0]; // Clear operation
            run_cycle(1'b1, 1'b0, alu_op_val, di_val, 8'h00);
            @(negedge Clk);
            if (g !== 1'b1) begin
                $sformat(fail_msg, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit%0d test on 0xFF: Expected g=1, got %0b", bit_idx, g);
                $fatal(1, fail_msg);
            end
        end

        // All tests passed
        $display("PASS: [REQ_ALU_BIT_MANIPULATION]");
        $finish;
    end

endmodule
