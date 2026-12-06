module tb_REQ_DEST_REGISTER_WRITE;
    // DUT signals
    logic cpuoff, gie, oscoff, scg1;
    logic [15:0] pc_sw;
    logic pc_sw_wr;
    logic [15:0] reg_dest, reg_src;
    logic [3:0] status;
    logic [3:0] alu_stat;
    logic [3:0] alu_stat_wr;
    logic inst_bw;
    logic [15:0] inst_dest, inst_src;
    logic mclk;
    logic [15:0] pc;
    logic puc;
    logic [15:0] reg_dest_val;
    logic reg_dest_wr;
    logic reg_pc_call;
    logic [15:0] reg_sp_val;
    logic reg_sp_wr;
    logic reg_sr_wr;
    logic reg_sr_clr;
    logic reg_incr;
    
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
    
    // Testbench variables
    logic [15:0] expected_dest;
    logic [15:0] expected_src;
    logic [15:0] test_value;
    logic [15:0] expected_value;
    int test_num;
    
    // Clock generation
    initial begin
        mclk = 0;
        forever #5 mclk = ~mclk;
    end
    
    // Task to reset DUT
    task reset_dut;
        begin
            puc = 1;
            alu_stat = 4'b0000;
            alu_stat_wr = 4'b0000;
            inst_bw = 0;
            inst_dest = 16'h0000;
            inst_src = 16'h0000;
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
        end
    endtask
    
    // Task to perform a write operation and check result
    task write_register;
        input [15:0] dest_sel;
        input [15:0] value;
        input bw;
        input [15:0] expected_result;
        input integer test_id;
        begin
            // Drive stimulus at negedge
            @(negedge mclk);
            inst_dest = dest_sel;
            reg_dest_val = value;
            inst_bw = bw;
            reg_dest_wr = 1;
            
            // Wait for posedge (write occurs) then negedge (output settles)
            @(posedge mclk);
            @(negedge mclk);
            
            // Sample output while inst_dest is still held
            if (reg_dest !== expected_result) begin
                $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] test %0d: expected %h, got %h", test_id, expected_result, reg_dest);
            end
            
            // Deassert write and clear inst_dest
            reg_dest_wr = 0;
            inst_dest = 16'h0000;
            @(negedge mclk);
        end
    endtask
    
    // Task to test a specific register
    task test_register;
        input integer reg_num;
        input [15:0] test_val;
        input bw;
        input integer test_id;
        logic [15:0] expected;
        logic [15:0] dest_sel;
        begin
            dest_sel = 16'h0001 << reg_num;
            if (bw) begin
                expected = {8'h00, test_val[7:0]};
            end else begin
                expected = test_val;
            end
            // Special handling for r1 (stack pointer) - bit 0 masked
            if (reg_num == 1) begin
                expected[0] = 0;
            end
            write_register(dest_sel, test_val, bw, expected, test_id);
        end
    endtask
    
    // Main test sequence
    initial begin
        // Initialize all signals
        alu_stat = 4'b0000;
        alu_stat_wr = 4'b0000;
        inst_bw = 0;
        inst_dest = 16'h0000;
        inst_src = 16'h0000;
        mclk = 0;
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
        
        // Reset
        reset_dut();
        
        // Test word writes for registers r1, r3-r15
        test_register(1, 16'h1234, 0, 1);
        test_register(3, 16'hABCD, 0, 2);
        test_register(4, 16'h5678, 0, 3);
        test_register(5, 16'h9ABC, 0, 4);
        test_register(6, 16'hDEF0, 0, 5);
        test_register(7, 16'h1234, 0, 6);
        test_register(8, 16'h5678, 0, 7);
        test_register(9, 16'h9ABC, 0, 8);
        test_register(10, 16'hDEF0, 0, 9);
        test_register(11, 16'h1234, 0, 10);
        test_register(12, 16'h5678, 0, 11);
        test_register(13, 16'h9ABC, 0, 12);
        test_register(14, 16'hDEF0, 0, 13);
        test_register(15, 16'h1234, 0, 14);
        
        // Test byte writes for registers r1, r3-r15
        test_register(1, 16'h12FF, 1, 15);
        test_register(3, 16'hAB7F, 1, 16);
        test_register(4, 16'h56A5, 1, 17);
        test_register(5, 16'h9A3C, 1, 18);
        test_register(6, 16'hDE5A, 1, 19);
        test_register(7, 16'h12F0, 1, 20);
        test_register(8, 16'h56AB, 1, 21);
        test_register(9, 16'h9AFF, 1, 22);
        test_register(10, 16'hDE01, 1, 23);
        test_register(11, 16'h12CD, 1, 24);
        test_register(12, 16'h56EF, 1, 25);
        test_register(13, 16'h9A12, 1, 26);
        test_register(14, 16'hDE34, 1, 27);
        test_register(15, 16'h1256, 1, 28);
        
        // Test byte write with nonzero upper byte
        write_register(16'h0008, 16'hAB7F, 1, 16'h007F, 29);
        
        // Test odd stack pointer destination (r1 with odd value)
        write_register(16'h0002, 16'h1235, 0, 16'h1234, 30);
        
        // All tests passed
        $display("PASS: [REQ_DEST_REGISTER_WRITE]");
        $finish;
    end
    
endmodule
