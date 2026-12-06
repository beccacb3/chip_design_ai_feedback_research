`timescale 1ns/1ps

module tb_REQ_REGISTER_INCREMENT;
    // DUT signals
    logic        cpuoff, gie, oscoff, pc_sw_wr, scg1;
    logic [15:0] pc_sw, reg_dest, reg_src;
    logic [3:0]  status;
    logic [3:0]  alu_stat;
    logic [3:0]  alu_stat_wr;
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
    int test_num;
    logic [15:0] expected_src;
    logic [15:0] expected_dest;
    logic [15:0] expected_pc_sw;
    logic [15:0] expected_status;
    logic [15:0] expected_r1, expected_r2, expected_r3, expected_r4, expected_r5;
    logic [15:0] expected_r6, expected_r7, expected_r8, expected_r9, expected_r10;
    logic [15:0] expected_r11, expected_r12, expected_r13, expected_r14, expected_r15;

    // Task to initialize DUT
    task reset_dut;
        begin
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
            @(posedge mclk);
            #1;
            // Initialize expected values
            expected_r1 = 16'h0000;
            expected_r2 = 16'h0000;
            expected_r3 = 16'h0000;
            expected_r4 = 16'h0000;
            expected_r5 = 16'h0000;
            expected_r6 = 16'h0000;
            expected_r7 = 16'h0000;
            expected_r8 = 16'h0000;
            expected_r9 = 16'h0000;
            expected_r10 = 16'h0000;
            expected_r11 = 16'h0000;
            expected_r12 = 16'h0000;
            expected_r13 = 16'h0000;
            expected_r14 = 16'h0000;
            expected_r15 = 16'h0000;
        end
    endtask

    // Task to write a register value
    task write_reg;
        input [15:0] reg_sel;
        input [15:0] value;
        begin
            inst_dest = reg_sel;
            reg_dest_val = value;
            reg_dest_wr = 1;
            @(posedge mclk);
            #1;
            reg_dest_wr = 0;
            inst_dest = 16'h0000;
            // Update expected value
            case (reg_sel)
                16'h0002: expected_r1 = value;
                16'h0004: expected_r2 = value;
                16'h0008: expected_r3 = value;
                16'h0010: expected_r4 = value;
                16'h0020: expected_r5 = value;
                16'h0040: expected_r6 = value;
                16'h0080: expected_r7 = value;
                16'h0100: expected_r8 = value;
                16'h0200: expected_r9 = value;
                16'h0400: expected_r10 = value;
                16'h0800: expected_r11 = value;
                16'h1000: expected_r12 = value;
                16'h2000: expected_r13 = value;
                16'h4000: expected_r14 = value;
                16'h8000: expected_r15 = value;
            endcase
        end
    endtask

    // Task to perform increment test
    task test_increment;
        input [15:0] reg_sel;
        input [15:0] initial_value;
        input        is_byte;
        input        is_r1;
        input        use_sr_clr;
        input string test_name;
        begin
            logic [15:0] expected_val;
            logic [15:0] actual_val;
            
            // Reset and setup
            reset_dut();
            
            // Write initial value to register
            write_reg(reg_sel, initial_value);
            
            // Setup increment
            inst_src = reg_sel;
            inst_bw = is_byte;
            reg_incr = 1;
            if (use_sr_clr) begin
                reg_sr_clr = 1;
                inst_src = 16'h0004; // r2 selected via inst_src_in
            end
            
            // Apply increment
            @(posedge mclk);
            #1;
            reg_incr = 0;
            reg_sr_clr = 0;
            
            // Calculate expected value
            if (use_sr_clr) begin
                expected_val = expected_r2;
                if (is_byte)
                    expected_val = (expected_val + 1) & 16'h00FF;
                else
                    expected_val = expected_val + 2;
                expected_r2 = expected_val;
            end else if (is_r1) begin
                expected_val = expected_r1;
                if (is_byte)
                    expected_val = (expected_val + 1) & 16'h00FF;
                else
                    expected_val = expected_val + 2;
                expected_val = expected_val & 16'hFFFE; // mask bit 0
                expected_r1 = expected_val;
            end else begin
                case (reg_sel)
                    16'h0008: begin
                        expected_val = expected_r3;
                        if (is_byte)
                            expected_val = (expected_val + 1) & 16'h00FF;
                        else
                            expected_val = expected_val + 2;
                        expected_r3 = expected_val;
                    end
                    16'h0010: begin
                        expected_val = expected_r4;
                        if (is_byte)
                            expected_val = (expected_val + 1) & 16'h00FF;
                        else
                            expected_val = expected_val + 2;
                        expected_r4 = expected_val;
                    end
                    16'h0020: begin
                        expected_val = expected_r5;
                        if (is_byte)
                            expected_val = (expected_val + 1) & 16'h00FF;
                        else
                            expected_val = expected_val + 2;
                        expected_r5 = expected_val;
                    end
                    16'h0040: begin
                        expected_val = expected_r6;
                        if (is_byte)
                            expected_val = (expected_val + 1) & 16'h00FF;
                        else
                            expected_val = expected_val + 2;
                        expected_r6 = expected_val;
                    end
                    16'h0080: begin
                        expected_val = expected_r7;
                        if (is_byte)
                            expected_val = (expected_val + 1) & 16'h00FF;
                        else
                            expected_val = expected_val + 2;
                        expected_r7 = expected_val;
                    end
                    16'h0100: begin
                        expected_val = expected_r8;
                        if (is_byte)
                            expected_val = (expected_val + 1) & 16'h00FF;
                        else
                            expected_val = expected_val + 2;
                        expected_r8 = expected_val;
                    end
                    16'h0200: begin
                        expected_val = expected_r9;
                        if (is_byte)
                            expected_val = (expected_val + 1) & 16'h00FF;
                        else
                            expected_val = expected_val + 2;
                        expected_r9 = expected_val;
                    end
                    16'h0400: begin
                        expected_val = expected_r10;
                        if (is_byte)
                            expected_val = (expected_val + 1) & 16'h00FF;
                        else
                            expected_val = expected_val + 2;
                        expected_r10 = expected_val;
                    end
                    16'h0800: begin
                        expected_val = expected_r11;
                        if (is_byte)
                            expected_val = (expected_val + 1) & 16'h00FF;
                        else
                            expected_val = expected_val + 2;
                        expected_r11 = expected_val;
                    end
                    16'h1000: begin
                        expected_val = expected_r12;
                        if (is_byte)
                            expected_val = (expected_val + 1) & 16'h00FF;
                        else
                            expected_val = expected_val + 2;
                        expected_r12 = expected_val;
                    end
                    16'h2000: begin
                        expected_val = expected_r13;
                        if (is_byte)
                            expected_val = (expected_val + 1) & 16'h00FF;
                        else
                            expected_val = expected_val + 2;
                        expected_r13 = expected_val;
                    end
                    16'h4000: begin
                        expected_val = expected_r14;
                        if (is_byte)
                            expected_val = (expected_val + 1) & 16'h00FF;
                        else
                            expected_val = expected_val + 2;
                        expected_r14 = expected_val;
                    end
                    16'h8000: begin
                        expected_val = expected_r15;
                        if (is_byte)
                            expected_val = (expected_val + 1) & 16'h00FF;
                        else
                            expected_val = expected_val + 2;
                        expected_r15 = expected_val;
                    end
                endcase
            end
            
            // Check reg_src output
            if (use_sr_clr) begin
                actual_val = reg_src;
                if (actual_val !== expected_val)
                    $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] %s: reg_src mismatch. Expected %04h, got %04h", test_name, expected_val, actual_val);
            end else begin
                actual_val = reg_src;
                if (actual_val !== expected_val)
                    $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] %s: reg_src mismatch. Expected %04h, got %04h", test_name, expected_val, actual_val);
            end
            
            // Check register value via reg_dest output
            inst_dest = reg_sel;
            #1;
            actual_val = reg_dest;
            if (actual_val !== expected_val)
                $fatal(1, "FAIL: [REQ_REGISTER_INCREMENT] %s: reg_dest mismatch. Expected %04h, got %04h", test_name, expected_val, actual_val);
            inst_dest = 16'h0000;
        end
    endtask

    // Main test sequence
    initial begin
        // Initialize
        reset_dut();
        
        // Test word increment r1
        test_increment(16'h0002, 16'h1234, 0, 1, 0, "word_increment_r1");
        
        // Test byte increment r1
        test_increment(16'h0002, 16'h12FF, 1, 1, 0, "byte_increment_r1");
        
        // Test word increment r3
        test_increment(16'h0008, 16'h1234, 0, 0, 0, "word_increment_r3");
        
        // Test byte increment r3
        test_increment(16'h0008, 16'h12FF, 1, 0, 0, "byte_increment_r3");
        
        // Test word increment r4
        test_increment(16'h0010, 16'h1234, 0, 0, 0, "word_increment_r4");
        
        // Test byte increment r4
        test_increment(16'h0010, 16'h12FF, 1, 0, 0, "byte_increment_r4");
        
        // Test word increment r5
        test_increment(16'h0020, 16'h1234, 0, 0, 0, "word_increment_r5");
        
        // Test byte increment r5
        test_increment(16'h0020, 16'h12FF, 1, 0, 0, "byte_increment_r5");
        
        // Test word increment r6
        test_increment(16'h0040, 16'h1234, 0, 0, 0, "word_increment_r6");
        
        // Test byte increment r6
        test_increment(16'h0040, 16'h12FF, 1, 0, 0, "byte_increment_r6");
        
        // Test word increment r7
        test_increment(16'h0080, 16'h1234, 0, 0, 0, "word_increment_r7");
        
        // Test byte increment r7
        test_increment(16'h0080, 16'h12FF, 1, 0, 0, "byte_increment_r7");
        
        // Test word increment r8
        test_increment(16'h0100, 16'h1234, 0, 0, 0, "word_increment_r8");
        
        // Test byte increment r8
        test_increment(16'h0100, 16'h12FF, 1, 0, 0, "byte_increment_r8");
        
        // Test word increment r9
        test_increment(16'h0200, 16'h1234, 0, 0, 0, "word_increment_r9");
        
        // Test byte increment r9
        test_increment(16'h0200, 16'h12FF, 1, 0, 0, "byte_increment_r9");
        
        // Test word increment r10
        test_increment(16'h0400, 16'h1234, 0, 0, 0, "word_increment_r10");
        
        // Test byte increment r10
        test_increment(16'h0400, 16'h12FF, 1, 0, 0, "byte_increment_r10");
        
        // Test word increment r11
        test_increment(16'h0800, 16'h1234, 0, 0, 0, "word_increment_r11");
        
        // Test byte increment r11
        test_increment(16'h0800, 16'h12FF, 1, 0, 0, "byte_increment_r11");
        
        // Test word increment r12
        test_increment(16'h1000, 16'h1234, 0, 0, 0, "word_increment_r12");
        
        // Test byte increment r12
        test_increment(16'h1000, 16'h12FF, 1, 0, 0, "byte_increment_r12");
        
        // Test word increment r13
        test_increment(16'h2000, 16'h1234, 0, 0, 0, "word_increment_r13");
        
        // Test byte increment r13
        test_increment(16'h2000, 16'h12FF, 1, 0, 0, "byte_increment_r13");
        
        // Test word increment r14
        test_increment(16'h4000, 16'h1234, 0, 0, 0, "word_increment_r14");
        
        // Test byte increment r14
        test_increment(16'h4000, 16'h12FF, 1, 0, 0, "byte_increment_r14");
        
        // Test word increment r15
        test_increment(16'h8000, 16'h1234, 0, 0, 0, "word_increment_r15");
        
        // Test byte increment r15
        test_increment(16'h8000, 16'h12FF, 1, 0, 0, "byte_increment_r15");
        
        // Test word increment wraparound
        test_increment(16'h0008, 16'hFFFE, 0, 0, 0, "word_increment_wraparound");
        
        // Test byte increment wraparound
        test_increment(16'h0008, 16'h00FF, 1, 0, 0, "byte_increment_wraparound");
        
        // Test increment with sr_clr
        test_increment(16'h0004, 16'h1234, 0, 0, 1, "increment_with_sr_clr");
        
        $display("PASS: [REQ_REGISTER_INCREMENT]");
        $finish;
    end

endmodule
