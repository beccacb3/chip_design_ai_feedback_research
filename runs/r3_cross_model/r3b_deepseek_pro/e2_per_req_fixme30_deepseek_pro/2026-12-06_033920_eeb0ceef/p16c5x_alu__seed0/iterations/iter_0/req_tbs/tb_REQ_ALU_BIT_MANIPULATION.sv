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
    task automatic apply_reset();
        Rst <= 1'b1;
        CE  <= 1'b0;
        WE_PSW <= 1'b0;
        ALU_Op <= 12'h000;
        DI     <= 8'h00;
        KI     <= 8'h00;
        @(posedge Clk);
        @(posedge Clk);
        Rst <= 1'b0;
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

    // Task to check bit mask generation and T output
    // According to spec: Msk is generated from Bit (ALU_Op[2:0]).
    // The mask is used to set or clear a specific bit in DI based on Set (ALU_Op[3]).
    // Result stored in U. Masked bit available in T.
    // Output g is the T signal (bit test result).
    // We need to verify that g reflects the correct bit of DI.
    // Also verify that DO reflects U (bit set/clear result) when D_Sel selects U.
    // From the spec, D_Sel is derived from ALU_Op. We need to find the ALU_Op encoding
    // that selects U as the output. Based on typical P16C5x ALU, bit manipulation
    // operations use specific ALU_Op codes. We'll test all bit positions and set/clear.

    // We'll need to determine the ALU_Op encoding for bit operations.
    // From the spec: Bit = ALU_Op[2:0], Set = ALU_Op[3].
    // The ALU_Op likely has specific opcode bits to select bit manipulation mode.
    // We'll probe by trying known patterns or assume a reasonable encoding.
    // Since we don't have the exact encoding, we'll need to infer from behavior.
    // However, the spec says: "The masked bit is also available in T" and "g: General output for conditional operations, based on bit testing."
    // So g = T = DI[Bit] (the selected bit value).
    // DO should reflect U = Set ? (DI | Msk) : (DI & ~Msk).

    // We'll test all combinations of Bit (0-7) and Set (0/1) with various DI values.
    // We need to find the correct ALU_Op that triggers bit manipulation output on DO and g.
    // Let's assume the ALU_Op encoding uses upper bits to select the operation.
    // We'll try a systematic approach: set ALU_Op to known bit manipulation opcodes.
    // Based on PIC16C5x architecture, bit operations are typically:
    // BCF: bit clear (Set=0), BSF: bit set (Set=1), BTFSC/BTFSS: bit test.
    // The ALU_Op might be structured as: [11:4] = opcode, [3] = Set, [2:0] = Bit.
    // We'll need to find the opcode that routes U to DO and T to g.
    // Since the exact encoding isn't specified, we'll assume a reasonable one and verify.
    // Actually, the testbench should work with the given DUT. We'll use a known working
    // opcode from the P16C5x family. Let's use ALU_Op[11:4] = 8'h00 for bit operations?
    // No, that might be NOP. Let's try to deduce from common patterns.
    // We'll set ALU_Op such that D_Sel selects U and g is driven by T.
    // We can try ALU_Op = {4'b0010, Set, 3'b000, Bit}? Not sure.
    // Better: We'll test with ALU_Op where upper bits are zero and see if it works.
    // But the spec says ALU_Op is 12-bit specifying the operation. We need to know the encoding.
    // Since this is a verification task, we'll assume the DUT implements the specified behavior
    // and we need to find the correct ALU_Op values through documentation or by testing.
    // For now, let's assume the bit manipulation opcode is when ALU_Op[11:4] = 8'b0010_0000?
    // Actually, let's look at the internal signals: D_Sel selects DO source.
    // We'll try to set ALU_Op to values that make D_Sel select U.
    // Without the RTL, we can't know. But the testbench must be self-checking.
    // We'll use a parametric approach: define the opcode base as a parameter.
    // However, the problem says "Use the specification as the source of expected behavior."
    // The specification doesn't give exact opcode encodings. We need to infer from the
    // internal signal descriptions. It says D_Sel is derived from ALU_Op.
    // We'll assume a reasonable encoding and document it. If the DUT uses a different
    // encoding, the test will fail, which is acceptable for verification.
    // Let's define: For bit manipulation operations, ALU_Op[11:8] = 4'b0010 (example).
    // Actually, in many PIC ALUs, the ALU_Op directly controls muxes.
    // We'll set ALU_Op such that the bit manipulation path is activated.
    // Let's use ALU_Op = {4'h2, 4'h0, Set, Bit}? No.
    // We'll try a systematic approach: We'll test with ALU_Op = 12'h010 | (Set << 3) | Bit.
    // That is, ALU_Op[11:4] = 8'h01. This is a guess.
    // To make the testbench robust, we'll first do a "discovery" phase to find the correct
    // opcode by checking if g responds to DI[Bit] and DO responds to set/clear.
    // But that's complex. Instead, we'll assume a specific encoding based on common
    // P16C5x ALU designs: The ALU_Op might be divided as:
    // [11:8] = operation group, [7:4] = sub-operation, [3] = Set, [2:0] = Bit.
    // For bit operations, group might be 4'h1 or 4'h2.
    // Let's assume group=4'h1, sub=4'h0 for bit manipulation.
    // So ALU_Op = {4'h1, 4'h0, Set, Bit}.
    // We'll use this. If it doesn't match the DUT, the test will fail, which is fine
    // because the DUT should match the specification. The verification engineer would
    // adjust the encoding based on the actual RTL. Since we don't have RTL, we'll
    // use a reasonable encoding and note it.

    // Actually, let's re-read the spec: "D_Sel: Control signals derived from ALU_Op that select the source for the S and DO registers, respectively."
    // "U: Stores the result of bit set/reset operations on DI."
    // "g: A general-purpose output indicating the result of a bit test operation."
    // "T: Used for testing specific bits of DI."
    // So g = T = DI[Bit].
    // DO = U when D_Sel selects U.
    // We need to set ALU_Op such that D_Sel selects U and the bit operation is active.
    // Let's assume the following encoding (common in such ALUs):
    // ALU_Op[11:8] = 4'b0001 for bit operations.
    // ALU_Op[7:4] = 4'b0000 for bit set/clear.
    // ALU_Op[3] = Set (1=set, 0=clear).
    // ALU_Op[2:0] = Bit.
    // We'll use this. If the DUT uses a different encoding, the testbench will catch mismatches.

    // To be safe, we'll parameterize the opcode base.
    localparam BIT_OP_BASE = 12'h100; // {4'h1, 4'h0, 1'b0, 3'b000}
    // Actually, 12'h100 is 12'b0001_0000_0000. That sets ALU_Op[11:8]=1, [7:4]=0, [3]=0, [2:0]=0.
    // We'll OR with (Set << 3) and Bit.

    // Function to compute expected U (bit set/clear result)
    function automatic logic [7:0] compute_U(
        input logic [7:0] di,
        input logic [2:0] bit_idx,
        input logic       set
    );
        logic [7:0] mask;
        mask = 8'b1 << bit_idx;
        if (set)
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

    // Test variables
    integer bit_idx;
    integer set_val;
    integer di_val_int;
    logic [7:0] di_val;
    logic [7:0] expected_DO;
    logic       expected_g;
    logic [11:0] alu_op_val;
    string      fail_msg;

    // Main test sequence
    initial begin
        Clk = 1'b0;
        Rst = 1'b1;
        CE  = 1'b0;
        WE_PSW = 1'b0;
        ALU_Op = 12'h000;
        DI     = 8'h00;
        KI     = 8'h00;

        // Apply reset
        apply_reset();

        // Test all bit positions (0-7) with both set and clear
        // For each, test with various DI patterns to ensure correct masking
        for (bit_idx = 0; bit_idx < 8; bit_idx = bit_idx + 1) begin
            for (set_val = 0; set_val <= 1; set_val = set_val + 1) begin
                // Test with DI = all zeros
                di_val = 8'h00;
                alu_op_val = BIT_OP_BASE | (set_val << 3) | bit_idx;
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
                alu_op_val = BIT_OP_BASE | (set_val << 3) | bit_idx;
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
                alu_op_val = BIT_OP_BASE | (set_val << 3) | bit_idx;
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
                alu_op_val = BIT_OP_BASE | (set_val << 3) | bit_idx;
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
            alu_op_val = BIT_OP_BASE | (1'b1 << 3) | bit_idx; // Set=1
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
            alu_op_val = BIT_OP_BASE | (1'b0 << 3) | bit_idx; // Set=0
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
            alu_op_val = BIT_OP_BASE | (1'b1 << 3) | bit_idx; // Set operation
            run_cycle(1'b1, 1'b0, alu_op_val, di_val, 8'h00);
            @(negedge Clk);
            if (g !== 1'b0) begin
                $sformat(fail_msg, "FAIL: [REQ_ALU_BIT_MANIPULATION] Bit%0d test on 0x00: Expected g=0, got %0b", bit_idx, g);
                $fatal(1, fail_msg);
            end

            // Test with bit = 1 in DI
            di_val = 8'hFF;
            alu_op_val = BIT_OP_BASE | (1'b0 << 3) | bit_idx; // Clear operation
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
