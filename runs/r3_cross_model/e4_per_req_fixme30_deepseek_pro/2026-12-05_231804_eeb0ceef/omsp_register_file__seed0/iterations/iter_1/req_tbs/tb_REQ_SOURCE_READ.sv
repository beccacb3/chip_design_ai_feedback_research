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

    // Expected register model
    logic [15:0] exp_regs [0:15];

    // Task to initialize all inputs to inactive state
    task automatic init_inputs();
        alu_stat        = 4'b0;
        alu_stat_wr     = 4'b0;
        inst_bw         = 1'b0;
        inst_dest       = 16'b0;
        inst_src        = 16'b0;
        pc              = 16'b0;
        puc             = 1'b0;
        reg_dest_val    = 16'b0;
        reg_dest_wr     = 1'b0;
        reg_pc_call     = 1'b0;
        reg_sp_val      = 16'b0;
        reg_sp_wr       = 1'b0;
        reg_sr_wr       = 1'b0;
        reg_sr_clr      = 1'b0;
        reg_incr        = 1'b0;
    endtask

    // Task to apply reset
    task automatic apply_reset();
        puc = 1'b1;
        @(posedge mclk);
        puc = 1'b0;
        // After reset, all registers should be 0
        for (int i = 0; i < 16; i++) begin
            exp_regs[i] = 16'b0;
        end
    endtask

    // Task to write a value to a specific register via DUT interface
    // Uses reg_dest_wr and inst_dest to write to general registers
    task automatic write_register(int reg_idx, logic [15:0] value);
        inst_dest = (1 << reg_idx);
        reg_dest_val = value;
        reg_dest_wr = 1'b1;
        inst_bw = 1'b0; // word operation
        @(posedge mclk);
        reg_dest_wr = 1'b0;
        inst_dest = 16'b0;
        // Update expected model
        exp_regs[reg_idx] = value;
        // r0 always reflects pc, so if we wrote r0, it will be overwritten by pc
        // We handle r0 separately in read checks
    endtask

    // Task to write to status register (r2) via reg_sr_wr
    // The DUT requires inst_dest to select r2 for the write to take effect
    task automatic write_status_register(logic [15:0] value);
        inst_dest = (1 << 2);
        reg_dest_val = value;
        reg_sr_wr = 1'b1;
        inst_bw = 1'b0;
        @(posedge mclk);
        reg_sr_wr = 1'b0;
        inst_dest = 16'b0;
        exp_regs[2] = value;
    endtask

    // Task to write to stack pointer (r1) via reg_sp_wr
    // The DUT requires inst_dest to select r1 for the write to take effect
    task automatic write_sp_register(logic [15:0] value);
        inst_dest = (1 << 1);
        reg_sp_val = value;
        reg_sp_wr = 1'b1;
        @(posedge mclk);
        reg_sp_wr = 1'b0;
        inst_dest = 16'b0;
        exp_regs[1] = value;
    endtask

    // Task to set PC value
    task automatic set_pc(logic [15:0] value);
        pc = value;
        // r0 always reflects pc
        exp_regs[0] = value;
    endtask

    // Task to check reg_src output against expected value
    task automatic check_reg_src(logic [15:0] expected, string scenario);
        @(negedge mclk); // sample after settling
        if (reg_src !== expected) begin
            $fatal(1, "FAIL: [REQ_SOURCE_READ] %s: reg_src = 0x%04h, expected = 0x%04h",
                   scenario, reg_src, expected);
        end
    endtask

    // Task to select source register and check output
    task automatic read_and_check(int reg_idx, string scenario);
        inst_src = (1 << reg_idx);
        reg_sr_clr = 1'b0;
        // Allow combinational propagation
        #1;
        check_reg_src(exp_regs[reg_idx], scenario);
        inst_src = 16'b0;
    endtask

    // Main test sequence
    initial begin
        init_inputs();
        apply_reset();

        // Initialize all registers with known values
        // r0 is special - always reflects pc
        set_pc(16'hA000);
        write_sp_register(16'h1111);        // r1
        write_status_register(16'h2222);     // r2
        write_register(3, 16'h3333);         // r3
        write_register(4, 16'h4444);         // r4
        write_register(5, 16'h5555);         // r5
        write_register(6, 16'h6666);         // r6
        write_register(7, 16'h7777);         // r7
        write_register(8, 16'h8888);         // r8
        write_register(9, 16'h9999);         // r9
        write_register(10, 16'hAAAA);        // r10
        write_register(11, 16'hBBBB);        // r11
        write_register(12, 16'hCCCC);        // r12
        write_register(13, 16'hDDDD);        // r13
        write_register(14, 16'hEEEE);        // r14
        write_register(15, 16'hFFFF);        // r15

        // Test read_r0: r0 should reflect current pc value
        read_and_check(0, "read_r0");

        // Test read_r1
        read_and_check(1, "read_r1");

        // Test read_r2
        read_and_check(2, "read_r2");

        // Test read_r3
        read_and_check(3, "read_r3");

        // Test read_r4
        read_and_check(4, "read_r4");

        // Test read_r5
        read_and_check(5, "read_r5");

        // Test read_r6
        read_and_check(6, "read_r6");

        // Test read_r7
        read_and_check(7, "read_r7");

        // Test read_r8
        read_and_check(8, "read_r8");

        // Test read_r9
        read_and_check(9, "read_r9");

        // Test read_r10
        read_and_check(10, "read_r10");

        // Test read_r11
        read_and_check(11, "read_r11");

        // Test read_r12
        read_and_check(12, "read_r12");

        // Test read_r13
        read_and_check(13, "read_r13");

        // Test read_r14
        read_and_check(14, "read_r14");

        // Test read_r15
        read_and_check(15, "read_r15");

        // Test read_with_sr_clr: when reg_sr_clr is asserted,
        // inst_src_in forces selection of r2 (bit 2) regardless of inst_src
        begin
            // Set inst_src to something other than r2
            inst_src = (1 << 5); // select r5
            reg_sr_clr = 1'b1;
            #1;
            // Should output r2 value regardless of inst_src
            check_reg_src(exp_regs[2], "read_with_sr_clr (inst_src=r5, sr_clr=1)");
            reg_sr_clr = 1'b0;
            inst_src = 16'b0;

            // Try with inst_src = 0
            inst_src = 16'b0;
            reg_sr_clr = 1'b1;
            #1;
            check_reg_src(exp_regs[2], "read_with_sr_clr (inst_src=0, sr_clr=1)");
            reg_sr_clr = 1'b0;

            // Try with inst_src selecting r15
            inst_src = (1 << 15);
            reg_sr_clr = 1'b1;
            #1;
            check_reg_src(exp_regs[2], "read_with_sr_clr (inst_src=r15, sr_clr=1)");
            reg_sr_clr = 1'b0;
            inst_src = 16'b0;
        end

        // Additional corner case: change pc and verify r0 tracks it
        set_pc(16'hDEAD);
        read_and_check(0, "read_r0_after_pc_change");

        // Additional corner case: write new value to r2 and verify sr_clr still works
        write_status_register(16'hBEEF);
        inst_src = (1 << 7); // select r7
        reg_sr_clr = 1'b1;
        #1;
        check_reg_src(exp_regs[2], "read_with_sr_clr_after_r2_update");
        reg_sr_clr = 1'b0;
        inst_src = 16'b0;

        // Verify that after sr_clr deassertion, normal selection resumes
        inst_src = (1 << 7);
        #1;
        check_reg_src(exp_regs[7], "read_r7_after_sr_clr_deassert");
        inst_src = 16'b0;

        $display("PASS: [REQ_SOURCE_READ]");
        $finish;
    end

endmodule
