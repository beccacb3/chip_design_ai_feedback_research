module tb_REQ_SOURCE_READ;
    // DUT signals
    logic               cpuoff;
    logic               gie;
    logic               oscoff;
    logic [15:0]        pc_sw;
    logic               pc_sw_wr;
    logic [15:0]        reg_dest;
    logic [15:0]        reg_src;
    logic               scg1;
    logic [3:0]         status;
    logic [3:0]         alu_stat;
    logic [3:0]         alu_stat_wr;
    logic               inst_bw;
    logic [15:0]        inst_dest;
    logic [15:0]        inst_src;
    logic               mclk;
    logic [15:0]        pc;
    logic               puc;
    logic [15:0]        reg_dest_val;
    logic               reg_dest_wr;
    logic               reg_pc_call;
    logic [15:0]        reg_sp_val;
    logic               reg_sp_wr;
    logic               reg_sr_wr;
    logic               reg_sr_clr;
    logic               reg_incr;

    // DUT instantiation
    omsp_register_file dut (
        .cpuoff         (cpuoff),
        .gie            (gie),
        .oscoff         (oscoff),
        .pc_sw          (pc_sw),
        .pc_sw_wr       (pc_sw_wr),
        .reg_dest       (reg_dest),
        .reg_src        (reg_src),
        .scg1           (scg1),
        .status         (status),
        .alu_stat       (alu_stat),
        .alu_stat_wr    (alu_stat_wr),
        .inst_bw        (inst_bw),
        .inst_dest      (inst_dest),
        .inst_src       (inst_src),
        .mclk           (mclk),
        .pc             (pc),
        .puc            (puc),
        .reg_dest_val   (reg_dest_val),
        .reg_dest_wr    (reg_dest_wr),
        .reg_sp_val     (reg_sp_val),
        .reg_sp_wr      (reg_sp_wr),
        .reg_sr_wr      (reg_sr_wr),
        .reg_sr_clr     (reg_sr_clr),
        .reg_incr       (reg_incr)
    );

    // Clock generation
    initial begin
        mclk = 1'b0;
        forever #5 mclk = ~mclk;
    end

    // Expected register values (tracked independently)
    logic [15:0] exp_r0;
    logic [15:0] exp_r1;
    logic [15:0] exp_r2;
    logic [15:0] exp_r3;
    logic [15:0] exp_r4;
    logic [15:0] exp_r5;
    logic [15:0] exp_r6;
    logic [15:0] exp_r7;
    logic [15:0] exp_r8;
    logic [15:0] exp_r9;
    logic [15:0] exp_r10;
    logic [15:0] exp_r11;
    logic [15:0] exp_r12;
    logic [15:0] exp_r13;
    logic [15:0] exp_r14;
    logic [15:0] exp_r15;

    // Task to apply reset
    task automatic apply_reset();
        puc <= 1'b1;
        @(posedge mclk);
        puc <= 1'b0;
        // After reset, all registers are 0
        exp_r0  = 16'h0000;
        exp_r1  = 16'h0000;
        exp_r2  = 16'h0000;
        exp_r3  = 16'h0000;
        exp_r4  = 16'h0000;
        exp_r5  = 16'h0000;
        exp_r6  = 16'h0000;
        exp_r7  = 16'h0000;
        exp_r8  = 16'h0000;
        exp_r9  = 16'h0000;
        exp_r10 = 16'h0000;
        exp_r11 = 16'h0000;
        exp_r12 = 16'h0000;
        exp_r13 = 16'h0000;
        exp_r14 = 16'h0000;
        exp_r15 = 16'h0000;
    endtask

    // Task to initialize all inputs to inactive state
    task automatic init_inputs();
        alu_stat      <= 4'b0000;
        alu_stat_wr   <= 4'b0000;
        inst_bw       <= 1'b0;
        inst_dest     <= 16'h0000;
        inst_src      <= 16'h0000;
        pc            <= 16'h0000;
        reg_dest_val  <= 16'h0000;
        reg_dest_wr   <= 1'b0;
        reg_pc_call   <= 1'b0;
        reg_sp_val    <= 16'h0000;
        reg_sp_wr     <= 1'b0;
        reg_sr_wr     <= 1'b0;
        reg_sr_clr    <= 1'b0;
        reg_incr      <= 1'b0;
    endtask

    // Task to write a value to a specific register via dest write
    // Drives stimulus on negedge so DUT samples stable values at posedge
    task automatic write_register(int reg_idx, logic [15:0] value);
        @(negedge mclk);
        inst_dest    = (1 << reg_idx);
        reg_dest_val = value;
        reg_dest_wr  = 1'b1;
        inst_bw      = 1'b0; // word operation
        @(posedge mclk);     // DUT samples here
        inst_dest    = 16'h0000;
        reg_dest_wr  = 1'b0;
        // Update expected value after write completes
        case (reg_idx)
            0:  exp_r0  = value;
            1:  exp_r1  = value;
            2:  exp_r2  = value;
            3:  exp_r3  = value;
            4:  exp_r4  = value;
            5:  exp_r5  = value;
            6:  exp_r6  = value;
            7:  exp_r7  = value;
            8:  exp_r8  = value;
            9:  exp_r9  = value;
            10: exp_r10 = value;
            11: exp_r11 = value;
            12: exp_r12 = value;
            13: exp_r13 = value;
            14: exp_r14 = value;
            15: exp_r15 = value;
        endcase
    endtask

    // Task to check reg_src output against expected value
    // Sample on negedge after DUT combinational logic has settled
    task automatic check_reg_src(logic [15:0] expected, string scenario);
        @(negedge mclk);
        if (reg_src !== expected) begin
            $fatal(1, "FAIL: [REQ_SOURCE_READ] %s: reg_src = 0x%04h, expected 0x%04h",
                   scenario, reg_src, expected);
        end
    endtask

    // Task to set inst_src and pc, then check reg_src
    // Drives stimulus on negedge, checks on following negedge
    task automatic test_read(int reg_idx, logic [15:0] pc_val, string scenario);
        logic [15:0] expected;
        @(negedge mclk);
        pc         = pc_val;
        inst_src   = (1 << reg_idx);
        reg_sr_clr = 1'b0;
        // Determine expected value
        if (reg_idx == 0) begin
            expected = pc_val; // r0 always reflects pc
        end else begin
            case (reg_idx)
                1:  expected = exp_r1;
                2:  expected = exp_r2;
                3:  expected = exp_r3;
                4:  expected = exp_r4;
                5:  expected = exp_r5;
                6:  expected = exp_r6;
                7:  expected = exp_r7;
                8:  expected = exp_r8;
                9:  expected = exp_r9;
                10: expected = exp_r10;
                11: expected = exp_r11;
                12: expected = exp_r12;
                13: expected = exp_r13;
                14: expected = exp_r14;
                15: expected = exp_r15;
                default: expected = 16'hxxxx;
            endcase
        end
        check_reg_src(expected, scenario);
    endtask

    // Main test sequence
    initial begin
        // Initialize inputs
        init_inputs();
        // Apply reset
        apply_reset();
        @(posedge mclk);

        // Preload registers with known values (except r0 which mirrors pc)
        // r0 is special: always reflects pc, so we don't write it directly
        // We'll write r1-r15 with distinct values
        write_register(1,  16'h1111);
        write_register(2,  16'h2222);
        write_register(3,  16'h3333);
        write_register(4,  16'h4444);
        write_register(5,  16'h5555);
        write_register(6,  16'h6666);
        write_register(7,  16'h7777);
        write_register(8,  16'h8888);
        write_register(9,  16'h9999);
        write_register(10, 16'hAAAA);
        write_register(11, 16'hBBBB);
        write_register(12, 16'hCCCC);
        write_register(13, 16'hDDDD);
        write_register(14, 16'hEEEE);
        write_register(15, 16'hFFFF);

        // Test read_r0: r0 should reflect current pc value
        test_read(0, 16'hDEAD, "read_r0 with pc=0xDEAD");
        test_read(0, 16'hBEEF, "read_r0 with pc=0xBEEF");

        // Test read_r1 through read_r15
        test_read(1,  16'h0000, "read_r1");
        test_read(2,  16'h0000, "read_r2");
        test_read(3,  16'h0000, "read_r3");
        test_read(4,  16'h0000, "read_r4");
        test_read(5,  16'h0000, "read_r5");
        test_read(6,  16'h0000, "read_r6");
        test_read(7,  16'h0000, "read_r7");
        test_read(8,  16'h0000, "read_r8");
        test_read(9,  16'h0000, "read_r9");
        test_read(10, 16'h0000, "read_r10");
        test_read(11, 16'h0000, "read_r11");
        test_read(12, 16'h0000, "read_r12");
        test_read(13, 16'h0000, "read_r13");
        test_read(14, 16'h0000, "read_r14");
        test_read(15, 16'h0000, "read_r15");

        // Test read_with_sr_clr: when reg_sr_clr is asserted,
        // inst_src_in forces selection of r2 (bit 2) regardless of inst_src
        // Set inst_src to something other than r2
        @(negedge mclk);
        inst_src   = (1 << 5); // select r5
        reg_sr_clr = 1'b1;
        pc         = 16'h0000;
        // Expected: r2 value (0x2222) because sr_clr forces r2 selection
        check_reg_src(exp_r2, "read_with_sr_clr (inst_src=r5, sr_clr=1)");

        // Try with inst_src = r0
        @(negedge mclk);
        inst_src   = (1 << 0);
        reg_sr_clr = 1'b1;
        pc         = 16'hCAFE;
        // Expected: still r2 value, not r0 (which would be pc)
        check_reg_src(exp_r2, "read_with_sr_clr (inst_src=r0, sr_clr=1)");

        // Try with inst_src = r15
        @(negedge mclk);
        inst_src   = (1 << 15);
        reg_sr_clr = 1'b1;
        check_reg_src(exp_r2, "read_with_sr_clr (inst_src=r15, sr_clr=1)");

        // Deassert sr_clr and verify normal operation resumes
        @(negedge mclk);
        reg_sr_clr = 1'b0;
        inst_src   = (1 << 5);
        check_reg_src(exp_r5, "read_r5 after sr_clr deasserted");

        // Verify r0 still tracks pc after sr_clr operations
        @(negedge mclk);
        inst_src   = (1 << 0);
        pc         = 16'h1234;
        check_reg_src(16'h1234, "read_r0 after sr_clr tests");

        $display("PASS: [REQ_SOURCE_READ]");
        $finish;
    end

endmodule
