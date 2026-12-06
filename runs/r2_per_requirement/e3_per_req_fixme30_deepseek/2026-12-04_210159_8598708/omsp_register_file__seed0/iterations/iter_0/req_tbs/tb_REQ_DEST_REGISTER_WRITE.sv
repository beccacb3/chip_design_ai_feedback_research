module tb_REQ_DEST_REGISTER_WRITE;
    // DUT signals
    logic        cpuoff, gie, oscoff, scg1;
    logic [15:0] pc_sw;
    logic        pc_sw_wr;
    logic [15:0] reg_dest, reg_src;
    logic  [3:0] status;
    logic  [3:0] alu_stat, alu_stat_wr;
    logic        inst_bw;
    logic [15:0] inst_dest, inst_src;
    logic        mclk = 0;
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
    always #5 mclk = ~mclk;

    // Testbench control
    initial begin
        // Initialize all inputs
        puc = 1;
        alu_stat = 4'b0;
        alu_stat_wr = 4'b0;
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

        // Reset
        @(negedge mclk);
        puc = 0;
        @(negedge mclk);

        // Test word writes to all registers r1-r15
        test_word_write(1, 16'h1234);
        test_word_write(3, 16'h2345);
        test_word_write(4, 16'h3456);
        test_word_write(5, 16'h4567);
        test_word_write(6, 16'h5678);
        test_word_write(7, 16'h6789);
        test_word_write(8, 16'h789A);
        test_word_write(9, 16'h89AB);
        test_word_write(10, 16'h9ABC);
        test_word_write(11, 16'hABCD);
        test_word_write(12, 16'hBCDE);
        test_word_write(13, 16'hCDEF);
        test_word_write(14, 16'hDEF0);
        test_word_write(15, 16'hEF01);

        // Test byte writes to all registers r1-r15
        test_byte_write(1, 16'h00AB);
        test_byte_write(3, 16'h00BC);
        test_byte_write(4, 16'h00CD);
        test_byte_write(5, 16'h00DE);
        test_byte_write(6, 16'h00EF);
        test_byte_write(7, 16'h00F0);
        test_byte_write(8, 16'h0001);
        test_byte_write(9, 16'h0012);
        test_byte_write(10, 16'h0023);
        test_byte_write(11, 16'h0034);
        test_byte_write(12, 16'h0045);
        test_byte_write(13, 16'h0056);
        test_byte_write(14, 16'h0067);
        test_byte_write(15, 16'h0078);

        // Test byte write with nonzero upper byte
        test_byte_write_nonzero_upper();

        // Test odd stack pointer destination
        test_odd_sp_destination();

        $display("PASS: [REQ_DEST_REGISTER_WRITE]");
        $finish;
    end

    // Task: Test word write to register
    task test_word_write(input int reg_num, input [15:0] value);
        logic [15:0] expected;
        begin
            @(negedge mclk);
            inst_dest = 16'h0001 << reg_num;
            reg_dest_val = value;
            reg_dest_wr = 1;
            inst_bw = 0;
            @(negedge mclk);
            reg_dest_wr = 0;
            inst_dest = 16'h0000;
            
            // Check register value
            @(negedge mclk);
            inst_dest = 16'h0001 << reg_num;
            @(posedge mclk);
            #1;
            expected = (reg_num == 1) ? (value & 16'hFFFE) : value;
            if (reg_dest !== expected) begin
                $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] Word write to r%0d: expected %04h, got %04h", reg_num, expected, reg_dest);
            end
            inst_dest = 16'h0000;
        end
    endtask

    // Task: Test byte write to register
    task test_byte_write(input int reg_num, input [15:0] value);
        logic [15:0] expected;
        begin
            @(negedge mclk);
            inst_dest = 16'h0001 << reg_num;
            reg_dest_val = value;
            reg_dest_wr = 1;
            inst_bw = 1;
            @(negedge mclk);
            reg_dest_wr = 0;
            inst_dest = 16'h0000;
            
            // Check register value
            @(negedge mclk);
            inst_dest = 16'h0001 << reg_num;
            @(posedge mclk);
            #1;
            expected = (reg_num == 1) ? (value & 16'h00FE) : (value & 16'h00FF);
            if (reg_dest !== expected) begin
                $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] Byte write to r%0d: expected %04h, got %04h", reg_num, expected, reg_dest);
            end
            inst_dest = 16'h0000;
        end
    endtask

    // Task: Test byte write with nonzero upper byte
    task test_byte_write_nonzero_upper();
        logic [15:0] expected;
        begin
            @(negedge mclk);
            inst_dest = 16'h0001 << 3;  // r3
            reg_dest_val = 16'hAB12;
            reg_dest_wr = 1;
            inst_bw = 1;
            @(negedge mclk);
            reg_dest_wr = 0;
            inst_dest = 16'h0000;
            
            // Check register value
            @(negedge mclk);
            inst_dest = 16'h0001 << 3;
            @(posedge mclk);
            #1;
            expected = 16'h0012;
            if (reg_dest !== expected) begin
                $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] Byte write with nonzero upper: expected %04h, got %04h", expected, reg_dest);
            end
            inst_dest = 16'h0000;
        end
    endtask

    // Task: Test odd stack pointer destination
    task test_odd_sp_destination();
        logic [15:0] expected;
        begin
            @(negedge mclk);
            inst_dest = 16'h0001 << 1;  // r1 (SP)
            reg_dest_val = 16'h1235;    // odd value
            reg_dest_wr = 1;
            inst_bw = 0;
            @(negedge mclk);
            reg_dest_wr = 0;
            inst_dest = 16'h0000;
            
            // Check register value
            @(negedge mclk);
            inst_dest = 16'h0001 << 1;
            @(posedge mclk);
            #1;
            expected = 16'h1234;  // bit 0 masked
            if (reg_dest !== expected) begin
                $fatal(1, "FAIL: [REQ_DEST_REGISTER_WRITE] Odd SP destination: expected %04h, got %04h", expected, reg_dest);
            end
            inst_dest = 16'h0000;
        end
    endtask

endmodule
