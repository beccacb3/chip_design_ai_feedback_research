module tb_REQ_REGISTER_INCREMENT;
    // DUT signals
    logic        cpuoff, gie, oscoff, scg1;
    logic [15:0] pc_sw;
    logic        pc_sw_wr;
    logic [15:0] reg_dest, reg_src;
    logic  [3:0] status;
    logic  [3:0] alu_stat;
    logic  [3:0] alu_stat_wr;
    logic        inst_bw;
    logic [15:0] inst_dest;
    logic [15:0] inst_src;
    logic        mclk;
    logic [15:0] pc;
    logic        puc;
    logic [15:0] reg_dest_val;
    logic        reg_dest_wr;
    logic        reg_pc_call;
    logic [15:0] reg_sp_val;
    logic        reg_sp_wr;
    logic        reg_sr_wr;
    logic        reg_sr_clr;
    logic        reg_incr;

    // DUT instantiation
    omsp_register_file dut (
        .cpuoff(cpuoff),
        .gie(gie),
        .oscoff(oscoff),
        .pc_sw(pc_sw),
        .pc_sw_wr(pc_sw_wr),
        .reg_dest(reg_dest),
        .reg_src(reg_src),
        .scg1(scg1),
        .status(status),
        .alu_stat(alu_stat),
        .alu_stat_wr(alu_stat_wr),
        .inst_bw(inst_bw),
        .inst_dest(inst_dest),
        .inst_src(inst_src),
        .mclk(mclk),
        .pc(pc),
        .puc(puc),
        .reg_dest_val(reg_dest_val),
        .reg_dest_wr(reg_dest_wr),
        .reg_pc_call(reg_pc_call),
        .reg_sp_val(reg_sp_val),
        .reg_sp_wr(reg_sp_wr),
        .reg_sr_wr(reg_sr_wr),
        .reg_sr_clr(reg_sr_clr),
        .reg_incr(reg_incr)
    );

    // Clock generation
    initial mclk = 0;
    always #5 mclk = ~mclk;

    // Test control
    logic [15:0] expected_regs [0:15];
    logic [15:0] expected_pc;
    logic [3:0]  expected_status;
    int test_num;

    // Task to initialize DUT
    task reset_dut();
        puc = 1;
        inst_bw = 0;
        inst_dest = 16'h0000;
        inst_src = 16'h0000;
        reg_dest_val = 16'h0000;
        reg_dest_wr = 0;
        reg_pc_call = 0;
        reg_sp_val = 16'h0000;
        reg_sp_wr = 0;
        reg_sr_wr = 0;
        reg_sr_clr = 0;
        reg_incr = 0;
        alu_stat = 4'h0;
        alu_stat_wr = 4'h0;
        pc = 16'h0000;
        @(posedge mclk);
        #1;
        puc = 0;
        // Initialize expected values
        for (int i = 0; i < 16; i++) expected_regs[i] = 16'h0000;
        expected_pc = 16'h0000;
        expected_status = 4'h0;
        @(posedge mclk);
        #1;
    endtask

    // Task to write a register
    task write_reg(input int reg_num, input logic [15:0] value);
        inst_dest = 16'h0001 << reg_num;
        reg_dest_val = value;
        reg_dest_wr = 1;
        @(posedge mclk);
        #1;
        reg_dest_wr = 0;
        inst_dest = 16'h0000;
        expected_regs[reg_num] = value;
        if (reg_num == 0) expected_pc = value;
        if (reg_num == 2) expected_status = value[3:0];
    endtask

    // Task to read a register value via reg_dest
    task read_reg(input int reg_num, output logic [15:0] value);
        inst_dest = 16'h0001 << reg_num;
        #1;
        value = reg_dest;
        inst_dest = 16'h0000;
    endtask

    // Task to perform increment test
    task test_increment(input int reg_num, input logic bw, input logic use_sr_clr);
        logic [15:0] init_val;
        logic [15:0] expected_val;
        logic [15:0] actual_val;
        logic [15:0] src_sel;
        
        // Initialize register with known value
        init_val = 16'hA5A5;
        if (reg_num == 1) init_val = 16'hA5A6; // Ensure bit0 set for SP masking test
        write_reg(reg_num, init_val);
        
        // Setup increment
        if (use_sr_clr) begin
            reg_sr_clr = 1;
            src_sel = 16'h0004; // R2 selected via inst_src_in
        end else begin
            reg_sr_clr = 0;
            src_sel = 16'h0001 << reg_num;
        end
        
        inst_src = src_sel;
        inst_bw = bw;
        reg_incr = 1;
        
        @(posedge mclk);
        #1;
        
        // Calculate expected value
        if (bw) begin
            expected_val = init_val + 1;
        end else begin
            expected_val = init_val + 2;
        end
        
        // SP (R1) masks bit 0
        if (reg_num == 1) begin
            expected_val[0] = 0;
        end
        
        // For SR clear case, R2 has special handling - bits [7:3] are cleared
        if (use_sr_clr) begin
            expected_val[7:3] = 5'h0;
        end
        
        // Read back the actual register value
        read_reg(reg_num, actual_val);
        
        // Check result
        if (actual_val !== expected_val) begin
            $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] R%0d %s increment mismatch: expected %04h, got %04h", 
                   reg_num, bw ? "byte" : "word", expected_val, actual_val);
        end
        
        // Also check reg_src output for non-SR-clear cases
        if (!use_sr_clr) begin
            if (reg_src !== expected_val) begin
                $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] R%0d %s reg_src mismatch: expected %04h, got %04h", 
                       reg_num, bw ? "byte" : "word", expected_val, reg_src);
            end
        end
        
        // Update expected state
        expected_regs[reg_num] = expected_val;
        if (reg_num == 2) expected_status = expected_val[3:0];
        
        // Cleanup
        reg_incr = 0;
        inst_src = 16'h0000;
        reg_sr_clr = 0;
        @(posedge mclk);
        #1;
    endtask

    // Main test sequence
    initial begin
        // Initialize
        reset_dut();
        
        // Test all registers R1-R15 with word and byte increments
        for (int r = 1; r <= 15; r++) begin
            test_increment(r, 0, 0); // word
            test_increment(r, 1, 0); // byte
        end
        
        // Test wraparound
        write_reg(3, 16'hFFFE);
        inst_src = 16'h0008; // R3
        inst_bw = 0;
        reg_incr = 1;
        @(posedge mclk);
        #1;
        if (reg_src !== 16'h0000) begin
            $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] word wraparound mismatch: expected 0000, got %04h", reg_src);
        end
        expected_regs[3] = 16'h0000;
        reg_incr = 0;
        inst_src = 16'h0000;
        @(posedge mclk);
        #1;
        
        write_reg(3, 16'h00FF);
        inst_src = 16'h0008; // R3
        inst_bw = 1;
        reg_incr = 1;
        @(posedge mclk);
        #1;
        if (reg_src !== 16'h0100) begin
            $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] byte wraparound mismatch: expected 0100, got %04h", reg_src);
        end
        expected_regs[3] = 16'h0100;
        reg_incr = 0;
        inst_src = 16'h0000;
        @(posedge mclk);
        #1;
        
        // Test increment with SR clear
        write_reg(2, 16'h0005); // Set SR to known value
        test_increment(2, 0, 1); // word increment with SR clear
        test_increment(2, 1, 1); // byte increment with SR clear
        
        // All tests passed
        $display("PASS: [REQ_REGISTER_INCREMENT]");
        $finish;
    end

endmodule
