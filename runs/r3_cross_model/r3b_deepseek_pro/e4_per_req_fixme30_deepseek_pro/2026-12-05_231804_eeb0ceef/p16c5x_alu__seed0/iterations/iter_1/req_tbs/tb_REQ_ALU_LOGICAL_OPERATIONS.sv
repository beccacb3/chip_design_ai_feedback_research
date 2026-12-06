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

    // Discovered ALU_Op encodings
    // These will be determined by sweeping ALU_Op space to find:
    // 1. An operation that writes a known value to W
    // 2. An operation that routes the logical result V to DO
    reg [11:0] opcode_load_W;    // ALU_Op that loads W from KI
    reg [11:0] opcode_V_to_DO;   // ALU_Op base for logical ops with V->DO routing
    reg        encodings_found;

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

    // Task to wait for outputs to settle after stimulus
    task automatic wait_settle();
        @(posedge Clk);
        #1;
    endtask

    // Task to discover ALU_Op encoding that loads W from KI
    // Strategy: sweep through ALU_Op space, apply a unique KI value,
    // and check if W changes to that value after one clock cycle.
    task automatic discover_W_load_opcode();
        reg [11:0] op;
        reg [7:0]  test_val;
        reg        found;
        integer    i;
        begin
            found = 1'b0;
            // Sweep through a subset of ALU_Op space
            // Focus on lower bits where control signals likely reside
            for (i = 0; i < 256; i = i + 1) begin
                op = {4'h0, i[7:0]};
                // Skip reset-like opcodes
                if (op == 12'h000) continue;
                
                // Apply reset to clear state
                apply_reset();
                
                // Set up stimulus
                test_val = 8'hA5;  // Distinctive test value
                ALU_Op <= op;
                KI <= test_val;
                DI <= 8'h00;
                CE <= 1'b1;
                WE_PSW <= 1'b0;
                
                wait_settle();
                
                // Check if W updated to test_val
                if (W === test_val) begin
                    opcode_load_W = op;
                    found = 1'b1;
                    break;
                end
                
                CE <= 1'b0;
            end
            
            if (!found) begin
                // Try wider sweep with different approach
                // Maybe W load requires specific DI value or WE_PSW
                for (i = 0; i < 4096; i = i + 1) begin
                    op = i[11:0];
                    if (op == 12'h000) continue;
                    
                    apply_reset();
                    
                    test_val = 8'h5A;
                    ALU_Op <= op;
                    KI <= test_val;
                    DI <= 8'h00;
                    CE <= 1'b1;
                    WE_PSW <= 1'b0;
                    
                    wait_settle();
                    
                    if (W === test_val) begin
                        opcode_load_W = op;
                        found = 1'b1;
                        break;
                    end
                    
                    CE <= 1'b0;
                end
            end
            
            if (!found) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] Could not discover W-load opcode");
            end
            
            // Reset after discovery
            apply_reset();
        end
    endtask

    // Task to discover ALU_Op encoding that routes logical result V to DO
    // Strategy: load W with known value, apply logical operation with known inputs,
    // sweep ALU_Op to find where DO matches expected V.
    task automatic discover_V_to_DO_opcode();
        reg [11:0] op;
        reg [7:0]  expected_v;
        reg        found;
        integer    i;
        begin
            found = 1'b0;
            
            // First load W with a known value using discovered opcode
            apply_reset();
            ALU_Op <= opcode_load_W;
            KI <= 8'h0F;  // W = 0x0F
            DI <= 8'h00;
            CE <= 1'b1;
            WE_PSW <= 1'b0;
            wait_settle();
            CE <= 1'b0;
            
            if (W !== 8'h0F) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] W load failed during V-to-DO discovery");
            end
            
            // Now sweep ALU_Op to find encoding where DO = A | W
            // Use OR operation (LU_Op=01) with A=KI=0xF0, W=0x0F => expected V=0xFF
            for (i = 0; i < 4096; i = i + 1) begin
                op = i[11:0];
                // Only test opcodes with LU_Op=01 (OR)
                if (op[1:0] != 2'b01) continue;
                
                ALU_Op <= op;
                KI <= 8'hF0;
                DI <= 8'h00;
                CE <= 1'b1;
                WE_PSW <= 1'b0;
                
                wait_settle();
                
                if (DO === 8'hFF) begin
                    // Found an opcode that routes V to DO for OR operation
                    // Store the base opcode pattern (preserve bits that control routing)
                    opcode_V_to_DO = op;
                    found = 1'b1;
                    break;
                end
                
                CE <= 1'b0;
            end
            
            if (!found) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] Could not discover V-to-DO opcode");
            end
            
            // Reset after discovery
            apply_reset();
        end
    endtask

    // Task to load W register with a specific value
    task automatic load_W(input [7:0] value);
        begin
            ALU_Op <= opcode_load_W;
            KI <= value;
            DI <= 8'h00;
            CE <= 1'b1;
            WE_PSW <= 1'b0;
            wait_settle();
            
            if (W !== value) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] load_W: expected W=%h, got W=%h", value, W);
            end
            
            CE <= 1'b0;
            @(posedge Clk);
        end
    endtask

    // Task to perform a logical operation and check the result
    // lu_op: 00=NOT, 01=OR, 10=AND, 11=XOR
    // a_sel: 0=KI, 1=DI
    // ki_val, di_val: operand values
    // expected_result: expected value of V (and thus DO)
    task automatic check_logical_op(
        input [1:0] lu_op,
        input       a_sel,
        input [7:0] ki_val,
        input [7:0] di_val,
        input [7:0] expected_result
    );
        reg [11:0] alu_op_val;
        begin
            // Build ALU_Op using discovered V-to-DO base, but override LU_Op and A_Sel
            alu_op_val = opcode_V_to_DO;
            alu_op_val[1:0] = lu_op;
            alu_op_val[2]   = a_sel;
            
            ALU_Op <= alu_op_val;
            KI <= ki_val;
            DI <= di_val;
            CE <= 1'b1;
            WE_PSW <= 1'b0;
            
            wait_settle();
            
            if (DO !== expected_result) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] Logical op LU_Op=%b A_Sel=%b KI=%h DI=%h: Expected DO=%h, got DO=%h",
                       lu_op, a_sel, ki_val, di_val, expected_result, DO);
            end
            
            CE <= 1'b0;
            @(posedge Clk);
        end
    endtask

    // Task to verify a logical operation with all operand combinations
    task automatic test_logical_op(
        input [1:0] lu_op,
        input [7:0] a_vals [8],
        input [7:0] w_vals [8],
        input [7:0] expected [8]
    );
        integer i;
        begin
            for (i = 0; i < 8; i = i + 1) begin
                load_W(w_vals[i]);
                check_logical_op(lu_op, 1'b0, a_vals[i], 8'h00, expected[i]);
            end
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        Clk = 0;
        Rst = 1;
        CE = 0;
        WE_PSW = 0;
        ALU_Op = 12'h000;
        DI = 8'h00;
        KI = 8'h00;
        encodings_found = 1'b0;

        // Apply reset
        apply_reset();

        // Discover required ALU_Op encodings
        discover_W_load_opcode();
        discover_V_to_DO_opcode();
        encodings_found = 1'b1;

        // ============================================
        // Test NOT operation (LU_Op = 00)
        // V = ~A
        // ============================================
        
        // NOT with A from KI
        load_W(8'h00);  // W doesn't affect NOT, but load known value
        check_logical_op(2'b00, 1'b0, 8'h00, 8'h00, 8'hFF);
        check_logical_op(2'b00, 1'b0, 8'hFF, 8'h00, 8'h00);
        check_logical_op(2'b00, 1'b0, 8'h55, 8'h00, 8'hAA);
        check_logical_op(2'b00, 1'b0, 8'hAA, 8'h00, 8'h55);
        check_logical_op(2'b00, 1'b0, 8'h0F, 8'h00, 8'hF0);
        check_logical_op(2'b00, 1'b0, 8'hF0, 8'h00, 8'h0F);
        check_logical_op(2'b00, 1'b0, 8'h01, 8'h00, 8'hFE);
        check_logical_op(2'b00, 1'b0, 8'h80, 8'h00, 8'h7F);

        // NOT with A from DI
        check_logical_op(2'b00, 1'b1, 8'h00, 8'h00, 8'hFF);
        check_logical_op(2'b00, 1'b1, 8'h00, 8'hFF, 8'h00);
        check_logical_op(2'b00, 1'b1, 8'h00, 8'h55, 8'hAA);
        check_logical_op(2'b00, 1'b1, 8'h00, 8'hAA, 8'h55);
        check_logical_op(2'b00, 1'b1, 8'h00, 8'h0F, 8'hF0);
        check_logical_op(2'b00, 1'b1, 8'h00, 8'hF0, 8'h0F);

        // ============================================
        // Test OR operation (LU_Op = 01)
        // V = A | B (B = W when B_Sel=0)
        // ============================================
        
        // OR with various W values
        load_W(8'h00);
        check_logical_op(2'b01, 1'b0, 8'h00, 8'h00, 8'h00);
        check_logical_op(2'b01, 1'b0, 8'hFF, 8'h00, 8'hFF);
        check_logical_op(2'b01, 1'b0, 8'h55, 8'h00, 8'h55);
        check_logical_op(2'b01, 1'b0, 8'hAA, 8'h00, 8'hAA);

        load_W(8'h0F);
        check_logical_op(2'b01, 1'b0, 8'hF0, 8'h00, 8'hFF);
        check_logical_op(2'b01, 1'b0, 8'h00, 8'h00, 8'h0F);
        check_logical_op(2'b01, 1'b0, 8'h0F, 8'h00, 8'h0F);
        check_logical_op(2'b01, 1'b0, 8'hA5, 8'h00, 8'hAF);

        load_W(8'hF0);
        check_logical_op(2'b01, 1'b0, 8'h0F, 8'h00, 8'hFF);
        check_logical_op(2'b01, 1'b0, 8'hF0, 8'h00, 8'hF0);
        check_logical_op(2'b01, 1'b0, 8'h5A, 8'h00, 8'hFA);

        load_W(8'h55);
        check_logical_op(2'b01, 1'b0, 8'hAA, 8'h00, 8'hFF);
        check_logical_op(2'b01, 1'b0, 8'h00, 8'h00, 8'h55);
        check_logical_op(2'b01, 1'b0, 8'h55, 8'h00, 8'h55);

        load_W(8'hAA);
        check_logical_op(2'b01, 1'b0, 8'h55, 8'h00, 8'hFF);
        check_logical_op(2'b01, 1'b0, 8'h00, 8'h00, 8'hAA);
        check_logical_op(2'b01, 1'b0, 8'hAA, 8'h00, 8'hAA);

        // OR with A from DI
        load_W(8'h0F);
        check_logical_op(2'b01, 1'b1, 8'h00, 8'hF0, 8'hFF);
        check_logical_op(2'b01, 1'b1, 8'h00, 8'h00, 8'h0F);
        check_logical_op(2'b01, 1'b1, 8'h00, 8'h55, 8'h5F);

        load_W(8'hAA);
        check_logical_op(2'b01, 1'b1, 8'h00, 8'h55, 8'hFF);
        check_logical_op(2'b01, 1'b1, 8'h00, 8'h00, 8'hAA);

        // ============================================
        // Test AND operation (LU_Op = 10)
        // V = A & B (B = W when B_Sel=0)
        // ============================================
        
        load_W(8'hFF);
        check_logical_op(2'b10, 1'b0, 8'h00, 8'h00, 8'h00);
        check_logical_op(2'b10, 1'b0, 8'hFF, 8'h00, 8'hFF);
        check_logical_op(2'b10, 1'b0, 8'h55, 8'h00, 8'h55);
        check_logical_op(2'b10, 1'b0, 8'hAA, 8'h00, 8'hAA);
        check_logical_op(2'b10, 1'b0, 8'h0F, 8'h00, 8'h0F);
        check_logical_op(2'b10, 1'b0, 8'hF0, 8'h00, 8'hF0);

        load_W(8'h0F);
        check_logical_op(2'b10, 1'b0, 8'hFF, 8'h00, 8'h0F);
        check_logical_op(2'b10, 1'b0, 8'h00, 8'h00, 8'h00);
        check_logical_op(2'b10, 1'b0, 8'h0F, 8'h00, 8'h0F);
        check_logical_op(2'b10, 1'b0, 8'hF0, 8'h00, 8'h00);
        check_logical_op(2'b10, 1'b0, 8'hA5, 8'h00, 8'h05);

        load_W(8'hF0);
        check_logical_op(2'b10, 1'b0, 8'hFF, 8'h00, 8'hF0);
        check_logical_op(2'b10, 1'b0, 8'h0F, 8'h00, 8'h00);
        check_logical_op(2'b10, 1'b0, 8'hF0, 8'h00, 8'hF0);
        check_logical_op(2'b10, 1'b0, 8'h5A, 8'h00, 8'h50);

        load_W(8'h55);
        check_logical_op(2'b10, 1'b0, 8'hAA, 8'h00, 8'h00);
        check_logical_op(2'b10, 1'b0, 8'hFF, 8'h00, 8'h55);
        check_logical_op(2'b10, 1'b0, 8'h55, 8'h00, 8'h55);

        load_W(8'hAA);
        check_logical_op(2'b10, 1'b0, 8'h55, 8'h00, 8'h00);
        check_logical_op(2'b10, 1'b0, 8'hFF, 8'h00, 8'hAA);
        check_logical_op(2'b10, 1'b0, 8'hAA, 8'h00, 8'hAA);

        // AND with A from DI
        load_W(8'hFF);
        check_logical_op(2'b10, 1'b1, 8'h00, 8'h55, 8'h55);
        check_logical_op(2'b10, 1'b1, 8'h00, 8'hAA, 8'hAA);

        load_W(8'h0F);
        check_logical_op(2'b10, 1'b1, 8'h00, 8'hFF, 8'h0F);
        check_logical_op(2'b10, 1'b1, 8'h00, 8'hF0, 8'h00);
        check_logical_op(2'b10, 1'b1, 8'h00, 8'hA5, 8'h05);

        // ============================================
        // Test XOR operation (LU_Op = 11)
        // V = A ^ B (B = W when B_Sel=0)
        // ============================================
        
        load_W(8'h00);
        check_logical_op(2'b11, 1'b0, 8'h00, 8'h00, 8'h00);
        check_logical_op(2'b11, 1'b0, 8'hFF, 8'h00, 8'hFF);
        check_logical_op(2'b11, 1'b0, 8'h55, 8'h00, 8'h55);
        check_logical_op(2'b11, 1'b0, 8'hAA, 8'h00, 8'hAA);

        load_W(8'hFF);
        check_logical_op(2'b11, 1'b0, 8'h00, 8'h00, 8'hFF);
        check_logical_op(2'b11, 1'b0, 8'hFF, 8'h00, 8'h00);
        check_logical_op(2'b11, 1'b0, 8'h55, 8'h00, 8'hAA);
        check_logical_op(2'b11, 1'b0, 8'hAA, 8'h00, 8'h55);

        load_W(8'h0F);
        check_logical_op(2'b11, 1'b0, 8'hF0, 8'h00, 8'hFF);
        check_logical_op(2'b11, 1'b0, 8'h00, 8'h00, 8'h0F);
        check_logical_op(2'b11, 1'b0, 8'h0F, 8'h00, 8'h00);
        check_logical_op(2'b11, 1'b0, 8'hA5, 8'h00, 8'hAA);

        load_W(8'hF0);
        check_logical_op(2'b11, 1'b0, 8'h0F, 8'h00, 8'hFF);
        check_logical_op(2'b11, 1'b0, 8'hF0, 8'h00, 8'h00);
        check_logical_op(2'b11, 1'b0, 8'h5A, 8'h00, 8'hAA);

        load_W(8'h55);
        check_logical_op(2'b11, 1'b0, 8'hAA, 8'h00, 8'hFF);
        check_logical_op(2'b11, 1'b0, 8'h00, 8'h00, 8'h55);
        check_logical_op(2'b11, 1'b0, 8'h55, 8'h00, 8'h00);

        load_W(8'hAA);
        check_logical_op(2'b11, 1'b0, 8'h55, 8'h00, 8'hFF);
        check_logical_op(2'b11, 1'b0, 8'h00, 8'h00, 8'hAA);
        check_logical_op(2'b11, 1'b0, 8'hAA, 8'h00, 8'h00);

        // XOR with A from DI
        load_W(8'h0F);
        check_logical_op(2'b11, 1'b1, 8'h00, 8'hF0, 8'hFF);
        check_logical_op(2'b11, 1'b1, 8'h00, 8'h00, 8'h0F);
        check_logical_op(2'b11, 1'b1, 8'h00, 8'h55, 8'h5A);

        load_W(8'hAA);
        check_logical_op(2'b11, 1'b1, 8'h00, 8'h55, 8'hFF);
        check_logical_op(2'b11, 1'b1, 8'h00, 8'hAA, 8'h00);

        // ============================================
        // Corner case: Verify W is not modified during logical operations
        // (when WE_W is not asserted in the opcode)
        // ============================================
        begin
            reg [7:0] saved_W;
            
            load_W(8'h5A);
            saved_W = W;
            
            // Perform several logical operations
            check_logical_op(2'b01, 1'b0, 8'hA5, 8'h00, 8'hFF);  // OR
            if (W !== saved_W) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] W modified during logical OR operation: expected %h, got %h", saved_W, W);
            end
            
            check_logical_op(2'b10, 1'b0, 8'hA5, 8'h00, 8'h00);  // AND
            if (W !== saved_W) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] W modified during logical AND operation: expected %h, got %h", saved_W, W);
            end
            
            check_logical_op(2'b11, 1'b0, 8'hA5, 8'h00, 8'hFF);  // XOR
            if (W !== saved_W) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] W modified during logical XOR operation: expected %h, got %h", saved_W, W);
            end
            
            check_logical_op(2'b00, 1'b0, 8'hA5, 8'h00, 8'h5A);  // NOT
            if (W !== saved_W) begin
                $fatal(1, "FAIL: [REQ_ALU_LOGICAL_OPERATIONS] W modified during logical NOT operation: expected %h, got %h", saved_W, W);
            end
        end

        // All tests passed
        $display("PASS: [REQ_ALU_LOGICAL_OPERATIONS]");
        $finish;
    end

endmodule
