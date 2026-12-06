module tb_REQ_RESET;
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

    // Task to set all control inputs to inactive defaults
    task automatic set_defaults();
        inst_dest      = 16'h0000;
        inst_src       = 16'h0000;
        reg_dest_val   = 16'h0000;
        reg_dest_wr    = 1'b0;
        reg_sp_val     = 16'h0000;
        reg_sp_wr      = 1'b0;
        reg_sr_wr      = 1'b0;
        reg_sr_clr     = 1'b0;
        reg_incr       = 1'b0;
        reg_pc_call    = 1'b0;
        inst_bw        = 1'b0;
        alu_stat       = 4'h0;
        alu_stat_wr    = 4'h0;
        pc             = 16'h0000;
    endtask

    // Task to read a register value via reg_src
    task automatic read_register(int reg_idx, output logic [15:0] value);
        inst_dest  = 16'h0000;
        inst_src   = 16'(1 << reg_idx);
        reg_dest_wr = 1'b0;
        reg_sp_wr  = 1'b0;
        reg_sr_wr  = 1'b0;
        reg_sr_clr = 1'b0;
        reg_incr   = 1'b0;
        reg_pc_call = 1'b0;
        inst_bw    = 1'b0;
        alu_stat   = 4'h0;
        alu_stat_wr = 4'h0;
        reg_dest_val = 16'h0000;
        reg_sp_val = 16'h0000;
        pc         = 16'h0000;
        @(negedge mclk);
        value = reg_src;
    endtask

    // Task to check a single register is zero
    task automatic check_register_zero(int reg_idx, string context);
        logic [15:0] val;
        read_register(reg_idx, val);
        if (val !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_RESET] Register r%0d not zero %s. Expected 16'h0000, got 16'h%04h", reg_idx, context, val);
        end
    endtask

    // Task to check all registers r1-r15 are zero
    task automatic check_all_registers_zero(string context);
        for (int i = 1; i <= 15; i++) begin
            check_register_zero(i, context);
        end
    endtask

    // Task to check status flags and control bits are zero
    task automatic check_status_zero(string context);
        if (status !== 4'h0) begin
            $fatal(1, "FAIL: [REQ_RESET] Status flags not zero %s. Expected 4'h0, got 4'h%01h", context, status);
        end
        if (cpuoff !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] cpuoff not zero %s. Expected 1'b0, got 1'b%01b", context, cpuoff);
        end
        if (gie !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] gie not zero %s. Expected 1'b0, got 1'b%01b", context, gie);
        end
        if (oscoff !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] oscoff not zero %s. Expected 1'b0, got 1'b%01b", context, oscoff);
        end
        if (scg1 !== 1'b0) begin
            $fatal(1, "FAIL: [REQ_RESET] scg1 not zero %s. Expected 1'b0, got 1'b%01b", context, scg1);
        end
    endtask

    // Task to apply puc and wait for it to take effect
    task automatic apply_puc();
        puc = 1'b1;
        @(posedge mclk);
        @(negedge mclk);
        puc = 1'b0;
        @(negedge mclk);
    endtask

    // Task to write a value to a general-purpose register
    task automatic write_register(int reg_idx, logic [15:0] value);
        inst_dest    = 16'(1 << reg_idx);
        inst_src     = 16'h0000;
        reg_dest_val = value;
        reg_dest_wr  = 1'b1;
        reg_sp_wr    = 1'b0;
        reg_sr_wr    = 1'b0;
        reg_sr_clr   = 1'b0;
        reg_incr     = 1'b0;
        reg_pc_call  = 1'b0;
        inst_bw      = 1'b0;
        alu_stat     = 4'h0;
        alu_stat_wr  = 4'h0;
        reg_sp_val   = 16'h0000;
        pc           = 16'h0000;
        @(posedge mclk);
        @(negedge mclk);
        reg_dest_wr  = 1'b0;
    endtask

    // Task to write to status register r2
    task automatic write_status_register(logic [15:0] value);
        inst_dest    = 16'(1 << 2);
        inst_src     = 16'h0000;
        reg_dest_val = value;
        reg_dest_wr  = 1'b1;
        reg_sp_wr    = 1'b0;
        reg_sr_wr    = 1'b1;
        reg_sr_clr   = 1'b0;
        reg_incr     = 1'b0;
        reg_pc_call  = 1'b0;
        inst_bw      = 1'b0;
        alu_stat     = 4'h0;
        alu_stat_wr  = 4'h0;
        reg_sp_val   = 16'h0000;
        pc           = 16'h0000;
        @(posedge mclk);
        @(negedge mclk);
        reg_dest_wr  = 1'b0;
        reg_sr_wr    = 1'b0;
    endtask

    // Initial block for test sequence
    initial begin
        // Initialize all inputs
        mclk = 1'b0;
        puc  = 1'b0;
        set_defaults();

        // Wait a few cycles for initialization
        repeat(2) @(posedge mclk);

        // ============================================
        // Scenario 1: puc_asserted
        // ============================================
        $display("Running scenario: puc_asserted");
        set_defaults();
        apply_puc();
        check_all_registers_zero("after puc");
        check_status_zero("after puc");

        // ============================================
        // Scenario 2: puc_with_dest_write
        // ============================================
        $display("Running scenario: puc_with_dest_write");

        // First, write known values to several registers
        write_register(1,  16'hAAAA);
        write_register(3,  16'hBBBB);
        write_register(5,  16'hCCCC);
        write_register(15, 16'hDDDD);

        // Verify pre-puc values are present
        begin
            logic [15:0] val;
            read_register(1, val);
            if (val !== 16'hAAAA) begin
                $fatal(1, "FAIL: [REQ_RESET] Pre-puc write to r1 failed. Expected 16'hAAAA, got 16'h%04h", val);
            end
            read_register(3, val);
            if (val !== 16'hBBBB) begin
                $fatal(1, "FAIL: [REQ_RESET] Pre-puc write to r3 failed. Expected 16'hBBBB, got 16'h%04h", val);
            end
        end

        // Set up a destination write to r4
        inst_dest    = 16'(1 << 4);
        inst_src     = 16'h0000;
        reg_dest_val = 16'h1234;
        reg_dest_wr  = 1'b1;
        reg_sp_wr    = 1'b0;
        reg_sr_wr    = 1'b0;
        reg_sr_clr   = 1'b0;
        reg_incr     = 1'b0;
        reg_pc_call  = 1'b0;
        inst_bw      = 1'b0;
        alu_stat     = 4'h0;
        alu_stat_wr  = 4'h0;
        reg_sp_val   = 16'h0000;
        pc           = 16'h0000;

        // Assert puc while dest write is active
        puc = 1'b1;
        @(posedge mclk);
        @(negedge mclk);
        puc = 1'b0;
        reg_dest_wr = 1'b0;
        @(negedge mclk);

        // After puc, all registers must be zero despite concurrent write
        check_all_registers_zero("after puc with concurrent dest write");
        check_status_zero("after puc with concurrent dest write");

        // ============================================
        // Scenario 3: puc_with_sr_write
        // ============================================
        $display("Running scenario: puc_with_sr_write");

        // Write known values to registers including status register
        write_register(1, 16'hAAAA);
        write_status_register(16'h00F0);

        // Verify pre-puc values
        begin
            logic [15:0] val;
            read_register(1, val);
            if (val !== 16'hAAAA) begin
                $fatal(1, "FAIL: [REQ_RESET] Pre-puc write to r1 failed. Expected 16'hAAAA, got 16'h%04h", val);
            end
            read_register(2, val);
            if (val !== 16'h00F0) begin
                $fatal(1, "FAIL: [REQ_RESET] Pre-puc write to r2 failed. Expected 16'h00F0, got 16'h%04h", val);
            end
        end

        // Set up a status register write with all ALU flags active
        inst_dest    = 16'(1 << 2);
        inst_src     = 16'h0000;
        reg_dest_val = 16'hFFFF;
        reg_dest_wr  = 1'b1;
        reg_sp_wr    = 1'b0;
        reg_sr_wr    = 1'b1;
        reg_sr_clr   = 1'b0;
        reg_incr     = 1'b0;
        reg_pc_call  = 1'b0;
        inst_bw      = 1'b0;
        alu_stat     = 4'hF;
        alu_stat_wr  = 4'hF;
        reg_sp_val   = 16'h0000;
        pc           = 16'h0000;

        // Assert puc while status register write is active
        puc = 1'b1;
        @(posedge mclk);
        @(negedge mclk);
        puc = 1'b0;
        reg_dest_wr = 1'b0;
        reg_sr_wr   = 1'b0;
        alu_stat_wr = 4'h0;
        @(negedge mclk);

        // After puc, all registers must be zero despite concurrent sr write
        check_all_registers_zero("after puc with concurrent sr write");
        check_status_zero("after puc with concurrent sr write");

        // All checks passed
        $display("PASS: [REQ_RESET]");
        $finish;
    end
endmodule
