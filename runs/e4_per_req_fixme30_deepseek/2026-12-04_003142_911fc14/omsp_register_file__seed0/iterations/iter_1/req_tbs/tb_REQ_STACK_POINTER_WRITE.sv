module tb_REQ_STACK_POINTER_WRITE;
    // DUT signals
    logic        cpuoff;
    logic        gie;
    logic        oscoff;
    logic [15:0] pc_sw;
    logic        pc_sw_wr;
    logic [15:0] reg_dest;
    logic [15:0] reg_src;
    logic        scg1;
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
    initial begin
        mclk = 0;
        forever #5 mclk = ~mclk;
    end
    
    // Test variables
    logic [15:0] expected_sp;
    integer test_count;
    
    // Task to reset DUT
    task reset_dut();
        puc = 1;
        alu_stat = 4'b0;
        alu_stat_wr = 4'b0;
        inst_bw = 0;
        inst_dest = 16'b0;
        inst_src = 16'b0;
        pc = 16'h0000;
        reg_dest_val = 16'h0000;
        reg_dest_wr = 0;
        reg_pc_call = 0;
        reg_sp_val = 16'h0000;
        reg_sp_wr = 0;
        reg_sr_wr = 0;
        reg_sr_clr = 0;
        reg_incr = 0;
        @(negedge mclk);
        puc = 0;
        @(negedge mclk);
    endtask
    
    // Task to apply SP write
    task apply_sp_write(input [15:0] sp_val, input logic incr_en);
        @(negedge mclk);
        reg_sp_val = sp_val;
        reg_sp_wr = 1;
        reg_incr = incr_en;
        if (incr_en) begin
            inst_src = 16'h0002; // R1 (SP)
            inst_bw = 0; // word increment
        end
        @(negedge mclk);
        reg_sp_wr = 0;
        reg_incr = 0;
        inst_src = 16'b0;
    endtask
    
    // Task to check SP value by reading through reg_src
    task check_sp(input [15:0] expected, input string scenario);
        @(negedge mclk);
        inst_src = 16'h0002; // Select R1 (SP)
        #1; // Allow combinational logic to settle
        if (reg_src !== expected) begin
            $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] %s: SP mismatch. Expected %04h, got %04h", scenario, expected, reg_src);
        end
        inst_src = 16'b0;
    endtask
    
    // Task to perform destination write to SP
    task apply_dest_write(input [15:0] dest_val);
        @(negedge mclk);
        reg_dest_val = dest_val;
        reg_dest_wr = 1;
        inst_dest = 16'h0002; // R1 (SP)
        @(negedge mclk);
        reg_dest_wr = 0;
        inst_dest = 16'b0;
    endtask
    
    // Test 1: sp_write_active - basic SP write
    task test_sp_write_active();
        reset_dut();
        expected_sp = 16'h1234;
        apply_sp_write(16'h1234, 0);
        check_sp(expected_sp, "sp_write_active");
        $display("  sp_write_active: PASS");
    endtask
    
    // Test 2: sp_write_odd_value - odd value gets bit 0 masked
    task test_sp_write_odd_value();
        reset_dut();
        expected_sp = 16'h1235 & 16'hFFFE; // Mask bit 0
        apply_sp_write(16'h1235, 0);
        check_sp(expected_sp, "sp_write_odd_value");
        $display("  sp_write_odd_value: PASS");
    endtask
    
    // Test 3: sp_write_with_increment - SP write takes priority over increment
    task test_sp_write_with_increment();
        reset_dut();
        // First set SP to known value
        expected_sp = 16'h1000;
        apply_sp_write(16'h1000, 0);
        check_sp(expected_sp, "sp_write_with_increment setup");
        
        // Now write with increment enabled - SP write should take priority
        expected_sp = 16'h2000;
        apply_sp_write(16'h2000, 1);
        check_sp(expected_sp, "sp_write_with_increment");
        $display("  sp_write_with_increment: PASS");
    endtask
    
    // Test 4: destination_write_priority - dest write takes priority over SP write
    task test_destination_write_priority();
        reset_dut();
        // First set SP to known value
        expected_sp = 16'h3000;
        apply_sp_write(16'h3000, 0);
        check_sp(expected_sp, "destination_write_priority setup");
        
        // Now apply both SP write and dest write - dest should win
        expected_sp = 16'hABCD;
        @(negedge mclk);
        reg_sp_val = 16'h4000;
        reg_sp_wr = 1;
        reg_dest_val = 16'hABCD;
        reg_dest_wr = 1;
        inst_dest = 16'h0002; // R1 (SP)
        @(negedge mclk);
        reg_sp_wr = 0;
        reg_dest_wr = 0;
        inst_dest = 16'b0;
        check_sp(expected_sp, "destination_write_priority");
        $display("  destination_write_priority: PASS");
    endtask
    
    // Main test sequence
    initial begin
        test_count = 0;
        $display("Starting REQ_STACK_POINTER_WRITE tests...");
        
        test_sp_write_active();
        test_count++;
        
        test_sp_write_odd_value();
        test_count++;
        
        test_sp_write_with_increment();
        test_count++;
        
        test_destination_write_priority();
        test_count++;
        
        $display("PASS: [REQ_STACK_POINTER_WRITE]");
        $finish;
    end
    
    // Timeout watchdog
    initial begin
        #1000;
        $fatal(1, "FAIL: [REQ_STACK_POINTER_WRITE] Test timeout");
    end
    
endmodule
