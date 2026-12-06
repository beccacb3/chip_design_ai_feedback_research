module tb_REQ_SOURCE_READ;
    // DUT signals
    logic        cpuoff, gie, oscoff, scg1;
    logic [15:0] pc_sw, reg_dest, reg_src;
    logic        pc_sw_wr;
    logic  [3:0] status;
    logic  [3:0] alu_stat, alu_stat_wr;
    logic        inst_bw;
    logic [15:0] inst_dest, inst_src;
    logic        mclk, puc;
    logic [15:0] pc;
    logic [15:0] reg_dest_val;
    logic        reg_dest_wr, reg_pc_call;
    logic [15:0] reg_sp_val;
    logic        reg_sp_wr, reg_sr_wr, reg_sr_clr, reg_incr;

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

    // Testbench local variables
    logic [15:0] expected_regs [0:15];
    logic [15:0] expected_pc;
    int test_num;

    // Task to initialize all signals
    task initialize;
        alu_stat = 4'b0;
        alu_stat_wr = 4'b0;
        inst_bw = 0;
        inst_dest = 16'h0000;
        inst_src = 16'h0000;
        puc = 1;
        pc = 16'h0000;
        reg_dest_val = 16'h0000;
        reg_dest_wr = 0;
        reg_pc_call = 0;
        reg_sp_val = 16'h0000;
        reg_sp_wr = 0;
        reg_sr_wr = 0;
        reg_sr_clr = 0;
        reg_incr = 0;
        expected_pc = 16'h0000;
        for (int i = 0; i < 16; i++) expected_regs[i] = 16'h0000;
        test_num = 0;
    endtask

    // Task to apply reset
    task apply_reset;
        puc = 1;
        @(negedge mclk);
        @(posedge mclk);
        @(negedge mclk);
        puc = 0;
        @(posedge mclk);
        @(negedge mclk);
    endtask

    // Task to write a register
    task write_reg(input int reg_num, input logic [15:0] value);
        @(negedge mclk);
        inst_dest = 16'h0001 << reg_num;
        reg_dest_val = value;
        reg_dest_wr = 1;
        @(posedge mclk);
        #1; // Small delay to ensure DUT captures
        @(negedge mclk);
        inst_dest = 16'h0000;
        reg_dest_wr = 0;
        reg_dest_val = 16'h0000;
        expected_regs[reg_num] = value;
    endtask

    // Task to check reg_src output
    task check_reg_src(input int reg_num, input string test_name);
        logic [15:0] expected;
        @(negedge mclk);
        inst_src = 16'h0001 << reg_num;
        @(posedge mclk);
        #1;
        expected = (reg_num == 0) ? expected_pc : expected_regs[reg_num];
        if (reg_src !== expected) begin
            $fatal(1, "FAIL: [REQ_SOURCE_READ] %s: reg_src mismatch for r%0d: expected %04h, got %04h", 
                   test_name, reg_num, expected, reg_src);
        end
        inst_src = 16'h0000;
    endtask

    // Task to check reg_src with sr_clr
    task check_reg_src_sr_clr(input string test_name);
        @(negedge mclk);
        inst_src = 16'h0001; // Select r0, but sr_clr should force r2
        reg_sr_clr = 1;
        @(posedge mclk);
        #1;
        if (reg_src !== expected_regs[2]) begin
            $fatal(1, "FAIL: [REQ_SOURCE_READ] %s: reg_src mismatch with sr_clr: expected %04h, got %04h", 
                   test_name, expected_regs[2], reg_src);
        end
        reg_sr_clr = 0;
        inst_src = 16'h0000;
    endtask

    // Main test sequence
    initial begin
        initialize;
        apply_reset;
        
        // Write test values to all registers
        for (int i = 1; i < 16; i++) begin
            write_reg(i, 16'h1000 + i);
        end
        
        // Test reading r0 (PC)
        expected_pc = 16'hA5A5;
        @(negedge mclk);
        pc = expected_pc;
        @(posedge mclk);
        @(negedge mclk);
        check_reg_src(0, "read_r0");
        
        // Test reading r1
        check_reg_src(1, "read_r1");
        
        // Test reading r2 (status register)
        // Write to status register first
        @(negedge mclk);
        inst_dest = 16'h0004;
        reg_dest_val = 16'h1234;
        reg_dest_wr = 1;
        @(posedge mclk);
        #1;
        @(negedge mclk);
        inst_dest = 16'h0000;
        reg_dest_wr = 0;
        reg_dest_val = 16'h0000;
        expected_regs[2] = 16'h1234;
        check_reg_src(2, "read_r2");
        
        // Test reading r3
        check_reg_src(3, "read_r3");
        
        // Test reading r4
        check_reg_src(4, "read_r4");
        
        // Test reading r5
        check_reg_src(5, "read_r5");
        
        // Test reading r6
        check_reg_src(6, "read_r6");
        
        // Test reading r7
        check_reg_src(7, "read_r7");
        
        // Test reading r8
        check_reg_src(8, "read_r8");
        
        // Test reading r9
        check_reg_src(9, "read_r9");
        
        // Test reading r10
        check_reg_src(10, "read_r10");
        
        // Test reading r11
        check_reg_src(11, "read_r11");
        
        // Test reading r12
        check_reg_src(12, "read_r12");
        
        // Test reading r13
        check_reg_src(13, "read_r13");
        
        // Test reading r14
        check_reg_src(14, "read_r14");
        
        // Test reading r15
        check_reg_src(15, "read_r15");
        
        // Test with sr_clr forcing r2 selection
        check_reg_src_sr_clr("read_with_sr_clr");
        
        $display("PASS: [REQ_SOURCE_READ]");
        $finish;
    end

endmodule
