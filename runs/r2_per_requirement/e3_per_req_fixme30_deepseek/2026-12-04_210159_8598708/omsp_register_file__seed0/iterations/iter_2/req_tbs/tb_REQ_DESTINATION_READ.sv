module tb_REQ_DESTINATION_READ;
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
    initial begin
        mclk = 0;
        forever #5 mclk = ~mclk;
    end
    
    // Test variables
    logic [15:0] expected_regs [0:15];
    
    // Task to write a general-purpose register (r3-r15)
    task write_register(input int reg_num, input logic [15:0] value);
        begin
            @(negedge mclk);
            inst_dest = 16'h0001 << reg_num;
            reg_dest_val = value;
            reg_dest_wr = 1;
            inst_bw = 0;
            @(posedge mclk);
            #1;
            reg_dest_wr = 0;
            inst_dest = 16'h0000;
            expected_regs[reg_num] = value;
        end
    endtask
    
    // Task to write r1 (stack pointer) via dedicated SP write path
    task write_sp(input logic [15:0] value);
        begin
            @(negedge mclk);
            reg_sp_val = value;
            reg_sp_wr = 1;
            @(posedge mclk);
            #1;
            reg_sp_wr = 0;
            expected_regs[1] = value;
        end
    endtask
    
    // Task to write r2 (status register) via dedicated SR write path
    task write_sr(input logic [15:0] value);
        begin
            @(negedge mclk);
            reg_dest_val = value;
            reg_sr_wr = 1;
            @(posedge mclk);
            #1;
            reg_sr_wr = 0;
            expected_regs[2] = value;
        end
    endtask
    
    // Task to check reg_dest output with proper settling time
    task check_reg_dest(input int reg_num, input string reg_name);
        begin
            @(negedge mclk);
            inst_dest = 16'h0001 << reg_num;
            inst_src = 16'h0000;
            #5; // Allow combinational logic to settle
            if (reg_dest !== expected_regs[reg_num]) begin
                $fatal(1, "FAIL: [REQ_DESTINATION_READ] reg_dest mismatch for %s: expected %04h, got %04h", 
                       reg_name, expected_regs[reg_num], reg_dest);
            end
            inst_dest = 16'h0000;
        end
    endtask
    
    // Task to check r0 (PC) with proper settling time
    task check_r0(input logic [15:0] pc_value);
        begin
            @(negedge mclk);
            pc = pc_value;
            inst_dest = 16'h0001;
            inst_src = 16'h0000;
            #5; // Allow combinational logic to settle
            if (reg_dest !== pc_value) begin
                $fatal(1, "FAIL: [REQ_DESTINATION_READ] reg_dest mismatch for r0: expected %04h, got %04h", 
                       pc_value, reg_dest);
            end
            inst_dest = 16'h0000;
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize signals
        puc = 1;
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
        inst_bw = 0;
        alu_stat = 4'h0;
        alu_stat_wr = 4'h0;
        pc = 16'h0000;
        
        // Reset
        @(negedge mclk);
        puc = 1;
        @(posedge mclk);
        #1;
        puc = 0;
        
        // Initialize expected registers
        for (int i = 0; i < 16; i++) begin
            expected_regs[i] = 16'h0000;
        end
        
        // Test r0 (PC) - should always reflect pc input
        check_r0(16'h1234);
        
        // Test r1 (SP) - use dedicated SP write path
        write_sp(16'h1111);
        check_reg_dest(1, "r1");
        
        // Test r2 (status register) - use dedicated SR write path
        write_sr(16'h2222);
        check_reg_dest(2, "r2");
        
        // Test r3
        write_register(3, 16'h3333);
        check_reg_dest(3, "r3");
        
        // Test r4
        write_register(4, 16'h4444);
        check_reg_dest(4, "r4");
        
        // Test r5
        write_register(5, 16'h5555);
        check_reg_dest(5, "r5");
        
        // Test r6
        write_register(6, 16'h6666);
        check_reg_dest(6, "r6");
        
        // Test r7
        write_register(7, 16'h7777);
        check_reg_dest(7, "r7");
        
        // Test r8
        write_register(8, 16'h8888);
        check_reg_dest(8, "r8");
        
        // Test r9
        write_register(9, 16'h9999);
        check_reg_dest(9, "r9");
        
        // Test r10
        write_register(10, 16'hAAAA);
        check_reg_dest(10, "r10");
        
        // Test r11
        write_register(11, 16'hBBBB);
        check_reg_dest(11, "r11");
        
        // Test r12
        write_register(12, 16'hCCCC);
        check_reg_dest(12, "r12");
        
        // Test r13
        write_register(13, 16'hDDDD);
        check_reg_dest(13, "r13");
        
        // Test r14
        write_register(14, 16'hEEEE);
        check_reg_dest(14, "r14");
        
        // Test r15
        write_register(15, 16'hFFFF);
        check_reg_dest(15, "r15");
        
        // Verify r0 still reflects pc after other writes
        check_r0(16'hABCD);
        
        // Test with different pc values
        check_r0(16'h0000);
        check_r0(16'hFFFF);
        
        $display("PASS: [REQ_DESTINATION_READ]");
        $finish;
    end
    
endmodule
