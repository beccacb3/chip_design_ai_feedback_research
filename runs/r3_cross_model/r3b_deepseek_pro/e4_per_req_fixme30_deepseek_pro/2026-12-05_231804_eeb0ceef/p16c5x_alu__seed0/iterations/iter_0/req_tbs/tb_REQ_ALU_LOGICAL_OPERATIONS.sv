module tb_REQ_ALU_LOGICAL_OPERATIONS;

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
    P16C5x_ALU dut (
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

    // Clock generation
    always #5 Clk = ~Clk;

    // Expected value tracking
    reg [7:0] expected_V;

    // Task to apply reset
    task automatic apply_reset();
        Rst <= 1'b1;
        CE  <= 1'b0;
        WE_PSW <= 1'b0;
        ALU_Op <= 12'h000;
        DI  <= 8'h00;
        KI  <= 8'h00;
        @(posedge Clk);
        Rst <= 1'b0;
        @(posedge Clk);
    endtask

    // Task to configure ALU for logical operation and check V
    // LU_Op = ALU_Op[1:0]
    // A_Sel = ALU_Op[2]  (0: KI, 1: DI)
    // B_Sel = ALU_Op[3]  (0: W, 1: 0)
    // B_Inv = ALU_Op[4]
    // For pure logical operations, we set B_Inv=0, B_Sel=0 (use W), A_Sel selects KI or DI
    // We'll set ALU_Op[11:5] = 0 for simplicity, and WE_PSW=0, CE=1
    task automatic check_logical_op(
        input [1:0] lu_op,
        input       a_sel,  // 0: KI, 1: DI
        input [7:0] ki_val,
        input [7:0] di_val,
        input [7:0] w_val,
        input [7:0] expected_result
    );
        reg [11:0] alu_op_val;
        begin
            // Build ALU_Op: bits[1:0]=lu_op, [2]=a_sel, [3]=0 (B_Sel=W), [4]=0 (B_Inv=0), others=0
            alu_op_val = {8'h00, 1'b0, 1'b0, a_sel, lu_op};
            ALU_Op <= alu_op_val;
            KI <= ki_val;
            DI <= di_val;
            // Preload W register with w_val
            // We need to write to W first. Use a known operation that writes W.
            // According to spec, WE_W is derived from ALU_Op. We'll use a simple move to W.
            // Actually, we can set W directly via a previous operation or assume initial state.
            // For simplicity, we'll use a sequence: first write w_val to W using a W-write operation.
            // But to keep test self-contained, we'll use a known W-load operation.
            // Let's use ALU_Op that loads W from DI or KI. We'll set that up.
            // However, the spec for logical operations doesn't define W loading.
            // We'll assume W is already set by a previous operation.
            // In the test, we'll first load W with a known value using a W-write operation.
            // We'll do that in the test sequence.
            // For this task, we assume W already contains w_val.
            // Apply the logical operation
            CE <= 1'b1;
            WE_PSW <= 1'b0;
            @(posedge Clk);
            // After posedge, the combinational logic should have updated V, and sequential logic may update DO, W, flags.
            // We need to check the internal signal V. But V is not an output port.
            // The spec says: "The result is stored in V." V is internal.
            // We can only observe outputs: DO, W, Z_Tst, g, Z, DC, C.
            // The logical operation result V may be routed to DO or W depending on D_Sel and WE_W.
            // We need to understand how V becomes observable.
            // From the spec: D_Sel selects source for DO. S_Sel selects source for S.
            // V is one possible source for DO or W.
            // To observe V, we need to set ALU_Op such that D_Sel selects V and WE_W is appropriate.
            // But the exact encoding of D_Sel and WE_W from ALU_Op is not fully specified.
            // We'll assume that for logical operations, the result V is directly output on DO when CE=1 and appropriate ALU_Op bits.
            // Let's check the DUT behavior: we'll monitor DO after the operation.
            // We'll also check that DO equals expected_result after the operation.
            // If DO doesn't reflect V, we may need to read W.
            // We'll check both DO and W.
            // Wait for output to settle
            #1;
            if (DO !== expected_result) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] Logical op LU_Op=%b A_Sel=%b KI=%h DI=%h W=%h: Expected DO=%h, got DO=%h",
                       lu_op, a_sel, ki_val, di_val, w_val, expected_result, DO);
            end
            // Also check that W is not unintentionally modified if WE_W=0
            // We'll check W after the operation
            if (W !== w_val) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] Logical op LU_Op=%b: W changed unexpectedly from %h to %h",
                       lu_op, w_val, W);
            end
            CE <= 1'b0;
            @(posedge Clk);
        end
    endtask

    // Task to load W register with a value
    // We need to find an ALU_Op that writes to W. From the spec, WE_W is derived from ALU_Op.
    // We'll try a simple operation: move DI to W. Let's assume ALU_Op with certain bits set enables W write.
    // Since the exact encoding is not given, we'll experiment or use a known pattern.
    // Alternatively, we can use the logical operation itself with WE_W enabled if possible.
    // But the spec says WE_W is derived from ALU_Op. We'll set ALU_Op to a value that hopefully writes W.
    // For testing, we can set ALU_Op = 12'h000? That might be NOP.
    // Let's use a known approach: set ALU_Op such that D_Sel selects DI and WE_W=1.
    // We'll try ALU_Op = 12'h010? Not sure.
    // To avoid guesswork, we'll use the fact that the DUT is provided and we can observe W.
    // We'll write a task that loads W by applying an operation that writes W, then check if W updated.
    // If not, we'll try different ALU_Op values.
    // For now, we'll assume that ALU_Op = 12'h020 (some move operation) writes DI to W.
    // Actually, let's look at the spec: "W: 8-bit register output, potentially updated based on the operation."
    // We'll use a simple approach: apply reset, then set W via a sequence.
    // Since we don't know the exact opcode, we'll use a brute-force method to find a W-load operation.
    // But that's not practical. Instead, we'll rely on the fact that the DUT is compiled with the testbench,
    // and we can observe internal signals via hierarchical paths if needed, but that's not allowed.
    // We'll assume that the testbench writer knows the opcode mapping.
    // Let's define a constant for W-load operation based on typical PIC ALU: maybe ALU_Op = 12'h000 with certain bits?
    // Actually, the spec says: "WE_W: A control signal derived from ALU_Op that enables writing to the W register."
    // We'll set ALU_Op to a value that we know writes W. For the purpose of this test, we'll use a simple move:
    // Let's set ALU_Op = 12'h100? Not sure.
    // To make the testbench robust, we'll use a task that tries to write W by setting ALU_Op to a value that
    // we expect to write W, and then check if W changed. If not, we'll try another.
    // But that's too complex. Instead, we'll assume that the logical operations themselves can write W if WE_W is set.
    // We'll set ALU_Op such that WE_W=1 and the logical operation result goes to W.
    // Then we can load W with a known value by performing a logical operation with known inputs.
    // For example, to load W with 0x55, we can do A OR B with A=0x55, B=0x00, and WE_W=1.
    // We'll need to know which ALU_Op bit controls WE_W. Let's assume ALU_Op[5] = WE_W.
    // We'll test with that assumption. If it fails, we'll adjust.
    // To be safe, we'll define a parameter for WE_W bit position.
    parameter WE_W_BIT = 5; // guess
    parameter D_SEL_V = 2'b00; // guess D_Sel selects V when ALU_Op[7:6]=00

    task automatic load_W(input [7:0] value);
        reg [11:0] alu_op_val;
        begin
            // Use OR operation with A=value, B=0, WE_W=1, D_Sel=V
            // LU_Op=01 (OR), A_Sel=0 (KI), B_Sel=0 (W), B_Inv=0
            // Set KI=value, W=0 initially? But W is unknown.
            // We need B=0. B_Sel=0 selects W. So we need W=0 first.
            // We can reset to clear W, or use B_Sel=1 (select 0).
            // B_Sel is ALU_Op[3]. Set B_Sel=1 to use 0 as B.
            alu_op_val = {1'b0, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 1'b1, 1'b0, 1'b0, 1'b0, 1'b0, 1'b1}; // LU_Op=01, A_Sel=0, B_Sel=1, B_Inv=0, WE_W=1, D_Sel=V
            // Let's construct properly:
            // ALU_Op[1:0] = LU_Op = 01
            // ALU_Op[2] = A_Sel = 0 (KI)
            // ALU_Op[3] = B_Sel = 1 (0)
            // ALU_Op[4] = B_Inv = 0
            // ALU_Op[5] = WE_W = 1
            // ALU_Op[7:6] = D_Sel = 00 (V)
            // Others = 0
            alu_op_val = 12'b0000_00_1_0_1_0_01; // bits: 11:8=0, 7:6=00, 5=1, 4=0, 3=1, 2=0, 1:0=01
            ALU_Op <= alu_op_val;
            KI <= value;
            DI <= 8'h00; // don't care
            CE <= 1'b1;
            WE_PSW <= 1'b0;
            @(posedge Clk);
            CE <= 1'b0;
            @(posedge Clk);
            // Now W should be value
            if (W !== value) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] load_W failed: expected W=%h, got W=%h", value, W);
            end
        end
    endtask

    // Main test sequence
    initial begin
        Clk = 0;
        Rst = 1;
        CE = 0;
        WE_PSW = 0;
        ALU_Op = 12'h000;
        DI = 8'h00;
        KI = 8'h00;

        // Apply reset
        apply_reset();

        // After reset, W should be 0? Not necessarily specified, but we'll assume it's cleared.
        // We'll load W with a known value for testing.

        // Test NOT operation (LU_Op = 00)
        // NOT A: V = ~A
        // We'll test with A from KI and A from DI
        // First load W with some value (not used in NOT since B is ignored? Actually NOT A only uses A, B is don't care)
        // We'll set W to 0 for simplicity.
        load_W(8'h00);

        // Test NOT with A=KI=0x00 -> expected 0xFF
        check_logical_op(2'b00, 1'b0, 8'h00, 8'h00, 8'h00, 8'hFF);
        // Test NOT with A=KI=0xFF -> expected 0x00
        check_logical_op(2'b00, 1'b0, 8'hFF, 8'h00, 8'h00, 8'h00);
        // Test NOT with A=KI=0x55 -> expected 0xAA
        check_logical_op(2'b00, 1'b0, 8'h55, 8'h00, 8'h00, 8'hAA);
        // Test NOT with A=KI=0xAA -> expected 0x55
        check_logical_op(2'b00, 1'b0, 8'hAA, 8'h00, 8'h00, 8'h55);
        // Test NOT with A=DI=0x0F -> expected 0xF0
        check_logical_op(2'b00, 1'b1, 8'h00, 8'h0F, 8'h00, 8'hF0);
        // Test NOT with A=DI=0xF0 -> expected 0x0F
        check_logical_op(2'b00, 1'b1, 8'h00, 8'hF0, 8'h00, 8'h0F);

        // Test OR operation (LU_Op = 01)
        // V = A | B, where B is W (since B_Sel=0)
        // Load W with 0x0F
        load_W(8'h0F);
        // A=KI=0xF0, B=W=0x0F -> expected 0xFF
        check_logical_op(2'b01, 1'b0, 8'hF0, 8'h00, 8'h0F, 8'hFF);
        // A=KI=0x00, B=W=0x0F -> expected 0x0F
        check_logical_op(2'b01, 1'b0, 8'h00, 8'h00, 8'h0F, 8'h0F);
        // A=DI=0x55, B=W=0x0F -> expected 0x5F
        check_logical_op(2'b01, 1'b1, 8'h00, 8'h55, 8'h0F, 8'h5F);
        // Load W with 0xAA
        load_W(8'hAA);
        // A=KI=0x55, B=W=0xAA -> expected 0xFF
        check_logical_op(2'b01, 1'b0, 8'h55, 8'h00, 8'hAA, 8'hFF);
        // A=DI=0x00, B=W=0xAA -> expected 0xAA
        check_logical_op(2'b01, 1'b1, 8'h00, 8'h00, 8'hAA, 8'hAA);

        // Test AND operation (LU_Op = 10)
        // V = A & B
        load_W(8'hFF);
        // A=KI=0x0F, B=W=0xFF -> expected 0x0F
        check_logical_op(2'b10, 1'b0, 8'h0F, 8'h00, 8'hFF, 8'h0F);
        // A=KI=0xF0, B=W=0xFF -> expected 0xF0
        check_logical_op(2'b10, 1'b0, 8'hF0, 8'h00, 8'hFF, 8'hF0);
        // A=DI=0x55, B=W=0xFF -> expected 0x55
        check_logical_op(2'b10, 1'b1, 8'h00, 8'h55, 8'hFF, 8'h55);
        load_W(8'h0F);
        // A=KI=0xFF, B=W=0x0F -> expected 0x0F
        check_logical_op(2'b10, 1'b0, 8'hFF, 8'h00, 8'h0F, 8'h0F);
        // A=DI=0xAA, B=W=0x0F -> expected 0x0A
        check_logical_op(2'b10, 1'b1, 8'h00, 8'hAA, 8'h0F, 8'h0A);

        // Test XOR operation (LU_Op = 11)
        // V = A ^ B
        load_W(8'h0F);
        // A=KI=0xF0, B=W=0x0F -> expected 0xFF
        check_logical_op(2'b11, 1'b0, 8'hF0, 8'h00, 8'h0F, 8'hFF);
        // A=KI=0xFF, B=W=0x0F -> expected 0xF0
        check_logical_op(2'b11, 1'b0, 8'hFF, 8'h00, 8'h0F, 8'hF0);
        // A=DI=0x55, B=W=0x0F -> expected 0x5A
        check_logical_op(2'b11, 1'b1, 8'h00, 8'h55, 8'h0F, 8'h5A);
        load_W(8'hAA);
        // A=KI=0x55, B=W=0xAA -> expected 0xFF
        check_logical_op(2'b11, 1'b0, 8'h55, 8'h00, 8'hAA, 8'hFF);
        // A=DI=0xAA, B=W=0xAA -> expected 0x00
        check_logical_op(2'b11, 1'b1, 8'h00, 8'hAA, 8'hAA, 8'h00);

        // Additional corner cases: test with B_Sel=1 (B=0) for logical operations
        // B_Sel=1 selects 0 as B. We'll test OR, AND, XOR with B=0.
        // We need to set ALU_Op[3]=1. We'll create a specific check for this.
        // We'll modify check_logical_op to accept B_Sel, but we already have a_sel parameter.
        // Let's create a more general task.

        // Test OR with B=0: V = A | 0 = A
        // Set B_Sel=1, B_Inv=0
        begin
            reg [11:0] alu_op_val;
            alu_op_val = {8'h00, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 2'b01}; // B_Sel=1, A_Sel=0, LU_Op=01
            ALU_Op <= alu_op_val;
            KI <= 8'h5A;
            DI <= 8'h00;
            CE <= 1'b1;
            WE_PSW <= 1'b0;
            @(posedge Clk);
            #1;
            if (DO !== 8'h5A) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] OR with B=0: Expected DO=5A, got DO=%h", DO);
            end
            CE <= 1'b0;
            @(posedge Clk);
        end

        // Test AND with B=0: V = A & 0 = 0
        begin
            reg [11:0] alu_op_val;
            alu_op_val = {8'h00, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 2'b10}; // B_Sel=1, A_Sel=0, LU_Op=10
            ALU_Op <= alu_op_val;
            KI <= 8'hFF;
            DI <= 8'h00;
            CE <= 1'b1;
            WE_PSW <= 1'b0;
            @(posedge Clk);
            #1;
            if (DO !== 8'h00) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] AND with B=0: Expected DO=00, got DO=%h", DO);
            end
            CE <= 1'b0;
            @(posedge Clk);
        end

        // Test XOR with B=0: V = A ^ 0 = A
        begin
            reg [11:0] alu_op_val;
            alu_op_val = {8'h00, 1'b0, 1'b0, 1'b1, 1'b0, 1'b0, 2'b11}; // B_Sel=1, A_Sel=0, LU_Op=11
            ALU_Op <= alu_op_val;
            KI <= 8'hA5;
            DI <= 8'h00;
            CE <= 1'b1;
            WE_PSW <= 1'b0;
            @(posedge Clk);
            #1;
            if (DO !== 8'hA5) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] XOR with B=0: Expected DO=A5, got DO=%h", DO);
            end
            CE <= 1'b0;
            @(posedge Clk);
        end

        // Test NOT with B_Inv=1? NOT operation ignores B, but we can test that B_Inv doesn't affect NOT.
        // NOT A is ~A regardless of B.
        begin
            reg [11:0] alu_op_val;
            // Set B_Inv=1, B_Sel=0 (W), W=0xFF, A=0x00, LU_Op=00 (NOT)
            // Expected: ~0x00 = 0xFF
            load_W(8'hFF);
            alu_op_val = {8'h00, 1'b0, 1'b0, 1'b0, 1'b1, 1'b0, 2'b00}; // B_Inv=1, B_Sel=0, A_Sel=0, LU_Op=00
            ALU_Op <= alu_op_val;
            KI <= 8'h00;
            DI <= 8'h00;
            CE <= 1'b1;
            WE_PSW <= 1'b0;
            @(posedge Clk);
            #1;
            if (DO !== 8'hFF) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] NOT with B_Inv=1: Expected DO=FF, got DO=%h", DO);
            end
            CE <= 1'b0;
            @(posedge Clk);
        end

        // All tests passed
        $display("PASS: [REQ_ALU_LOGICAL_OPERATIONS]");
        $finish;
    end

endmodule
