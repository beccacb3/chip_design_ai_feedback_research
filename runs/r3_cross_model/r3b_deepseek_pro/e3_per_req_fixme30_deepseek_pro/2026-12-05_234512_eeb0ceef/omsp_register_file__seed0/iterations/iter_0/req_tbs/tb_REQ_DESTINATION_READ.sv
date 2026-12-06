module tb_REQ_DESTINATION_READ;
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
        .reg_pc_call    (reg_pc_call),
        .reg_sp_val     (reg_sp_val),
        .reg_sp_wr      (reg_sp_wr),
        .reg_sr_wr      (reg_sr_wr),
        .reg_sr_clr     (reg_sr_clr),
        .reg_incr       (reg_incr)
    );

    // Clock generation
    always #5 mclk = ~mclk;

    // Expected register model
    logic [15:0] exp_regs [0:15];

    // Task to initialize DUT and model
    task automatic init();
        mclk = 0;
        puc = 1;
        alu_stat = 4'b0;
        alu_stat_wr = 4'b0;
        inst_bw = 0;
        inst_dest = 16'b0;
        inst_src = 16'b0;
        pc = 16'h0000;
        reg_dest_val = 16'b0;
        reg_dest_wr = 0;
        reg_pc_call = 0;
        reg_sp_val = 16'b0;
        reg_sp_wr = 0;
        reg_sr_wr = 0;
        reg_sr_clr = 0;
        reg_incr = 0;

        // Apply reset
        @(posedge mclk);
        puc = 0;
        @(posedge mclk);

        // Initialize expected model: all registers zero after reset
        for (int i = 0; i < 16; i++) begin
            exp_regs[i] = 16'h0000;
        end
    endtask

    // Task to write a value to a specific register via DUT interface
    task automatic write_reg(int reg_idx, logic [15:0] value);
        // Set up one-hot destination
        inst_dest = 16'b0;
        inst_dest[reg_idx] = 1'b1;
        reg_dest_val = value;
        reg_dest_wr = 1;
        inst_bw = 0; // word operation

        @(posedge mclk);
        reg_dest_wr = 0;
        inst_dest = 16'b0;
        @(posedge mclk);

        // Update expected model
        exp_regs[reg_idx] = value;
    endtask

    // Task to write to status register (r2) via sr_wr
    task automatic write_sr(logic [15:0] value);
        inst_dest = 16'h0004; // r2 one-hot
        reg_dest_val = value;
        reg_dest_wr = 1;
        reg_sr_wr = 1;
        inst_bw = 0;

        @(posedge mclk);
        reg_dest_wr = 0;
        reg_sr_wr = 0;
        inst_dest = 16'b0;
        @(posedge mclk);

        exp_regs[2] = value;
    endtask

    // Task to write to SP (r1) via sp_wr
    task automatic write_sp(logic [15:0] value);
        inst_dest = 16'h0002; // r1 one-hot
        reg_sp_val = value;
        reg_sp_wr = 1;
        inst_bw = 0;

        @(posedge mclk);
        reg_sp_wr = 0;
        inst_dest = 16'b0;
        @(posedge mclk);

        exp_regs[1] = value;
    endtask

    // Task to check reg_dest output against expected value
    task automatic check_dest(int reg_idx);
        logic [15:0] expected_val;
        // r0 always reflects current pc
        if (reg_idx == 0) begin
            expected_val = pc;
        end else begin
            expected_val = exp_regs[reg_idx];
        end

        // Set one-hot inst_dest
        inst_dest = 16'b0;
        inst_dest[reg_idx] = 1'b1;

        // Allow combinational propagation
        #1;

        if (reg_dest !== expected_val) begin
            $fatal(1, "FAIL: [REQ_DESTINATION_READ] reg_dest for r%0d mismatch. Expected: 0x%04h, Got: 0x%04h",
                   reg_idx, expected_val, reg_dest);
        end

        // Clear inst_dest
        inst_dest = 16'b0;
        #1;
    endtask

    // Main test sequence
    initial begin
        init();

        // Test r0: always reflects pc
        pc = 16'hA5A5;
        #1;
        check_dest(0);
        pc = 16'h1234;
        #1;
        check_dest(0);

        // Write known values to all registers r1-r15
        // r1 via sp_wr
        write_sp(16'h1111);
        // r2 via sr_wr
        write_sr(16'h2222);
        // r3-r15 via normal write
        for (int i = 3; i < 16; i++) begin
            write_reg(i, 16'h1000 + i);
        end

        // Now check all destinations
        check_dest(0);
        check_dest(1);
        check_dest(2);
        check_dest(3);
        check_dest(4);
        check_dest(5);
        check_dest(6);
        check_dest(7);
        check_dest(8);
        check_dest(9);
        check_dest(10);
        check_dest(11);
        check_dest(12);
        check_dest(13);
        check_dest(14);
        check_dest(15);

        // Additional corner: change pc and verify r0 tracks
        pc = 16'hDEAD;
        #1;
        check_dest(0);

        // Additional corner: write new values and re-check
        write_reg(5, 16'h5555);
        write_reg(10, 16'hAAAA);
        write_reg(15, 16'hFFFF);
        check_dest(5);
        check_dest(10);
        check_dest(15);

        // Verify that inst_dest=0 (no selection) does not cause false match
        // (reg_dest should be unknown or driven to some value, but we just ensure
        //  that our checks only run when one-hot is active)
        inst_dest = 16'b0;
        #1;
        // No check here, just ensuring no false positive

        $display("PASS: [REQ_DESTINATION_READ]");
        $finish;
    end

endmodule
