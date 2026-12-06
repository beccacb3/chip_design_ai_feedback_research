module tb_REQ_ALU_BIT_TEST;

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
    task automatic apply_reset();
        Rst <= 1'b1;
        CE  <= 1'b0;
        ALU_Op <= 12'h000;
        WE_PSW <= 1'b0;
        DI  <= 8'h00;
        KI  <= 8'h00;
        repeat(4) @(posedge Clk);
        Rst <= 1'b0;
        repeat(2) @(posedge Clk);
    endtask

    // Task to run a single ALU cycle with given inputs
    // Returns after posedge Clk so outputs are stable
    task automatic run_cycle(
        input [11:0] op,
        input        we_psw_val,
        input [7:0]  di_val,
        input [7:0]  ki_val
    );
        // Drive inputs before posedge
        @(negedge Clk);
        CE     <= 1'b1;
        ALU_Op <= op;
        WE_PSW <= we_psw_val;
        DI     <= di_val;
        KI     <= ki_val;
        @(posedge Clk);
        // Sample outputs after posedge
        #1;
    endtask

    // Task to check g output against expected value
    task automatic check_g(
        input        expected,
        input string scenario
    );
        if (g !== expected) begin
            $fatal(1, "FAIL: [REQ_ALU_BIT_TEST] Scenario '%s': g = %b, expected %b",
                   scenario, g, expected);
        end
    endtask

    // Helper to build ALU_Op for bit test operations
    // ALU_Op[8] = Tst (bit test enable)
    // ALU_Op[7] = Set (1: test if set, 0: test if clear)
    // ALU_Op[2:0] = Bit (which bit to test, 0-7)
    // Other bits set to 0 for isolation
    function automatic [11:0] build_bit_test_op(
        input bit tst,
        input bit set,
        input [2:0] bit_idx
    );
        build_bit_test_op = {3'b000, tst, set, 5'b00000, bit_idx};
    endfunction

    // Test procedure
    initial begin
        Clk = 1'b0;
        Rst = 1'b1;
        CE  = 1'b0;
        ALU_Op = 12'h000;
        WE_PSW = 1'b0;
        DI  = 8'h00;
        KI  = 8'h00;

        apply_reset();

        // ------------------------------------------------------------
        // Scenario 1: test_set_bit_present
        // Tst=1, Set=1, test a bit that IS set in DI
        // Expected: g = 1
        // ------------------------------------------------------------
        begin
            automatic logic [7:0] di_val = 8'b0010_0100; // bit 5 set, bit 2 set
            automatic logic [2:0] bit_idx = 3'd5;
            automatic logic [11:0] op = build_bit_test_op(1'b1, 1'b1, bit_idx);
            run_cycle(op, 1'b0, di_val, 8'h00);
            check_g(1'b1, "test_set_bit_present (bit 5)");
        end

        // ------------------------------------------------------------
        // Scenario 2: test_set_bit_absent
        // Tst=1, Set=1, test a bit that is NOT set in DI
        // Expected: g = 0
        // ------------------------------------------------------------
        begin
            automatic logic [7:0] di_val = 8'b0010_0100; // bit 6 is 0
            automatic logic [2:0] bit_idx = 3'd6;
            automatic logic [11:0] op = build_bit_test_op(1'b1, 1'b1, bit_idx);
            run_cycle(op, 1'b0, di_val, 8'h00);
            check_g(1'b0, "test_set_bit_absent (bit 6)");
        end

        // ------------------------------------------------------------
        // Scenario 3: test_clear_bit_present
        // Tst=1, Set=0, test a bit that IS clear (0) in DI
        // Expected: g = 1
        // ------------------------------------------------------------
        begin
            automatic logic [7:0] di_val = 8'b1101_1111; // bit 5 is 0
            automatic logic [2:0] bit_idx = 3'd5;
            automatic logic [11:0] op = build_bit_test_op(1'b1, 1'b0, bit_idx);
            run_cycle(op, 1'b0, di_val, 8'h00);
            check_g(1'b1, "test_clear_bit_present (bit 5)");
        end

        // ------------------------------------------------------------
        // Scenario 4: test_clear_bit_absent
        // Tst=1, Set=0, test a bit that is NOT clear (i.e., set) in DI
        // Expected: g = 0
        // ------------------------------------------------------------
        begin
            automatic logic [7:0] di_val = 8'b1101_1111; // bit 7 is 1
            automatic logic [2:0] bit_idx = 3'd7;
            automatic logic [11:0] op = build_bit_test_op(1'b1, 1'b0, bit_idx);
            run_cycle(op, 1'b0, di_val, 8'h00);
            check_g(1'b0, "test_clear_bit_absent (bit 7)");
        end

        // ------------------------------------------------------------
        // Scenario 5: no_test (Tst=0)
        // Tst=0, g should be 0 regardless of Set and DI bit values
        // ------------------------------------------------------------
        begin
            automatic logic [7:0] di_val = 8'b1111_1111; // all bits set
            automatic logic [2:0] bit_idx = 3'd0;
            // Tst=0, Set=1
            automatic logic [11:0] op1 = build_bit_test_op(1'b0, 1'b1, bit_idx);
            run_cycle(op1, 1'b0, di_val, 8'h00);
            check_g(1'b0, "no_test (Tst=0, Set=1, bit set)");

            // Tst=0, Set=0
            automatic logic [11:0] op2 = build_bit_test_op(1'b0, 1'b0, bit_idx);
            run_cycle(op2, 1'b0, di_val, 8'h00);
            check_g(1'b0, "no_test (Tst=0, Set=0, bit set)");

            // Also test with bit clear in DI
            di_val = 8'b0000_0000;
            automatic logic [11:0] op3 = build_bit_test_op(1'b0, 1'b1, 3'd7);
            run_cycle(op3, 1'b0, di_val, 8'h00);
            check_g(1'b0, "no_test (Tst=0, Set=1, bit clear)");

            automatic logic [11:0] op4 = build_bit_test_op(1'b0, 1'b0, 3'd7);
            run_cycle(op4, 1'b0, di_val, 8'h00);
            check_g(1'b0, "no_test (Tst=0, Set=0, bit clear)");
        end

        // ------------------------------------------------------------
        // Additional corner cases: test all bits 0-7
        // ------------------------------------------------------------
        begin
            automatic int i;
            for (i = 0; i < 8; i++) begin
                automatic logic [7:0] di_val = (1 << i);
                automatic logic [2:0] bit_idx = i[2:0];
                automatic logic [11:0] op;

                // Test set bit present
                op = build_bit_test_op(1'b1, 1'b1, bit_idx);
                run_cycle(op, 1'b0, di_val, 8'h00);
                check_g(1'b1, $sformatf("test_set_bit_present bit %0d", i));

                // Test set bit absent (other bits)
                if (i < 7) begin
                    automatic logic [2:0] other_bit = (i+1)[2:0];
                    op = build_bit_test_op(1'b1, 1'b1, other_bit);
                    run_cycle(op, 1'b0, di_val, 8'h00);
                    check_g(1'b0, $sformatf("test_set_bit_absent bit %0d (testing %0d)", i, i+1));
                end

                // Test clear bit present (inverted DI)
                di_val = ~(1 << i);
                op = build_bit_test_op(1'b1, 1'b0, bit_idx);
                run_cycle(op, 1'b0, di_val, 8'h00);
                check_g(1'b1, $sformatf("test_clear_bit_present bit %0d", i));

                // Test clear bit absent
                if (i < 7) begin
                    automatic logic [2:0] other_bit = (i+1)[2:0];
                    op = build_bit_test_op(1'b1, 1'b0, other_bit);
                    run_cycle(op, 1'b0, di_val, 8'h00);
                    check_g(1'b0, $sformatf("test_clear_bit_absent bit %0d (testing %0d)", i, i+1));
                end
            end
        end

        $display("PASS: [REQ_ALU_BIT_TEST]");
        $finish;
    end

endmodule
