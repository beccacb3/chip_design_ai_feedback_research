module tb_REQ_SOURCE_READ;
    // DUT signals
    logic        cpuoff, gie, oscoff, pc_sw_wr, scg1;
    logic [15:0] pc_sw, reg_dest, reg_src;
    logic  [3:0] status;
    logic  [3:0] alu_stat, alu_stat_wr;
    logic        inst_bw;
    logic [15:0] inst_dest, inst_src;
    logic        mclk;
    logic [15:0] pc;
    logic        puc;
    logic [15:0] reg_dest_val;
    logic        reg_dest_wr, reg_pc_call, reg_sp_wr, reg_sr_wr, reg_sr_clr, reg_incr;
    logic [15:0] reg_sp_val;
    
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
    
    // Testbench signals
    logic [15:0] expected_reg_src;
    logic [15:0] reg_values [0:15];
    int test_num;
    
    // Clock generation
    initial begin
        mclk = 0;
        forever #5 mclk = ~mclk;
    end
    
    // Task to write a register value
    task write_reg(input int reg_idx, input logic [15:0] value);
        begin
            @(negedge mclk);
            if (reg_idx == 1) begin
                // r1 is SP, use reg_sp_val/reg_sp_wr
                reg_sp_val = value;
                reg_sp_wr = 1;
                reg_dest_wr = 0;
                inst_dest = 16'b0;
            end else begin
                // General register write
                inst_dest = 16'b1 << reg_idx;
                reg_dest_val = value;
                reg_dest_wr = 1;
                reg_sp_wr = 0;
            end
            inst_bw = 0;
            @(posedge mclk);
            @(negedge mclk);
            reg_dest_wr = 0;
            reg_sp_wr = 0;
            inst_dest = 16'b0;
            reg_values[reg_idx] = value;
        end
    endtask
    
    // Task to check reg_src output
    task check_reg_src(input int reg_idx, input logic [15:0] expected, input string test_name);
        begin
            @(negedge mclk);
            inst_src = 16'b1 << reg_idx;
            inst_bw = 0;
            reg_sr_clr = 0;
            @(posedge mclk);
            #1;
            if (reg_src !== expected) begin
                $fatal(1, "FAIL: [REQ_SOURCE_READ] %s: expected %h, got %h", test_name, expected, reg_src);
            end
            inst_src = 16'b0;
        end
    endtask
    
    // Task to check reg_src with sr_clr
    task check_reg_src_sr_clr(input logic [15:0] expected, input string test_name);
        begin
            @(negedge mclk);
            inst_src = 16'hFFFF; // all ones, should be overridden
            reg_sr_clr = 1;
            @(posedge mclk);
            #1;
            if (reg_src !== expected) begin
                $fatal(1, "FAIL: [REQ_SOURCE_READ] %s: expected %h, got %h", test_name, expected, reg_src);
            end
            reg_sr_clr = 0;
            inst_src = 16'b0;
        end
    endtask
    
    initial begin
        // Initialize all signals
        alu_stat = 4'b0;
        alu_stat_wr = 4'b0;
        inst_bw = 0;
        inst_dest = 16'b0;
        inst_src = 16'b0;
        pc = 16'h0000;
        puc = 0;
        reg_dest_val = 16'h0000;
        reg_dest_wr = 0;
        reg_pc_call = 0;
        reg_sp_val = 16'h0000;
        reg_sp_wr = 0;
        reg_sr_wr = 0;
        reg_sr_clr = 0;
        reg_incr = 0;
        
        // Initialize expected register values
        for (int i = 0; i < 16; i++) reg_values[i] = 16'h0000;
        
        // Reset
        @(negedge mclk);
        puc = 1;
        @(posedge mclk);
        @(negedge mclk);
        puc = 0;
        @(posedge mclk);
        @(negedge mclk);
        
        // Write test values to registers
        write_reg(0, 16'h1234);  // r0 (PC)
        write_reg(1, 16'h1111);  // r1 (SP)
        write_reg(2, 16'h2222);  // r2 (SR)
        write_reg(3, 16'h3333);  // r3
        write_reg(4, 16'h4444);  // r4
        write_reg(5, 16'h5555);  // r5
        write_reg(6, 16'h6666);  // r6
        write_reg(7, 16'h7777);  // r7
        write_reg(8, 16'h8888);  // r8
        write_reg(9, 16'h9999);  // r9
        write_reg(10, 16'hAAAA); // r10
        write_reg(11, 16'hBBBB); // r11
        write_reg(12, 16'hCCCC); // r12
        write_reg(13, 16'hDDDD); // r13
        write_reg(14, 16'hEEEE); // r14
        write_reg(15, 16'hFFFF); // r15
        
        // Test r0 (PC)
        pc = 16'h1234;
        @(negedge mclk);
        check_reg_src(0, 16'h1234, "read_r0");
        
        // Test r1
        check_reg_src(1, 16'h1111, "read_r1");
        
        // Test r2
        check_reg_src(2, 16'h2222, "read_r2");
        
        // Test r3
        check_reg_src(3, 16'h3333, "read_r3");
        
        // Test r4
        check_reg_src(4, 16'h4444, "read_r4");
        
        // Test r5
        check_reg_src(5, 16'h5555, "read_r5");
        
        // Test r6
        check_reg_src(6, 16'h6666, "read_r6");
        
        // Test r7
        check_reg_src(7, 16'h7777, "read_r7");
        
        // Test r8
        check_reg_src(8, 16'h8888, "read_r8");
        
        // Test r9
        check_reg_src(9, 16'h9999, "read_r9");
        
        // Test r10
        check_reg_src(10, 16'hAAAA, "read_r10");
        
        // Test r11
        check_reg_src(11, 16'hBBBB, "read_r11");
        
        // Test r12
        check_reg_src(12, 16'hCCCC, "read_r12");
        
        // Test r13
        check_reg_src(13, 16'hDDDD, "read_r13");
        
        // Test r14
        check_reg_src(14, 16'hEEEE, "read_r14");
        
        // Test r15
        check_reg_src(15, 16'hFFFF, "read_r15");
        
        // Test with sr_clr - should force selection of r2
        check_reg_src_sr_clr(16'h2222, "read_with_sr_clr");
        
        // Additional test: verify r0 always reflects current pc
        pc = 16'hABCD;
        @(negedge mclk);
        check_reg_src(0, 16'hABCD, "read_r0_pc_update");
        
        $display("PASS: [REQ_SOURCE_READ]");
        $finish;
    end
    
endmodule
