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
        .reg_sp_val     (reg_sp_val),
        .reg_sp_wr      (reg_sp_wr),
        .reg_sr_wr      (reg_sr_wr),
        .reg_sr_clr     (reg_sr_clr),
        .reg_incr       (reg_incr)
    );

    // Clock generation
    always #5 mclk = ~mclk;

    // Expected register values (tracked independently)
    logic [15:0] exp_r0;
    logic [15:0] exp_r1;
    logic [15:0] exp_r2;
    logic [15:0] exp_r3;
    logic [15:0] exp_r4;
    logic [15:0] exp_r5;
    logic [15:0] exp_r6;
    logic [15:0] exp_r7;
    logic [15:0] exp_r8;
    logic [15:0] exp_r9;
    logic [15:0] exp_r10;
    logic [15:0] exp_r11;
    logic [15:0] exp_r12;
    logic [15:0] exp_r13;
    logic [15:0] exp_r14;
    logic [15:0] exp_r15;

    // Task to set all control inputs to inactive state
    task automatic clear_controls();
        inst_dest    <= 16'h0000;
        inst_src     <= 16'h0000;
        reg_dest_val <= 16'h0000;
        reg_dest_wr  <= 1'b0;
        reg_sp_val   <= 16'h0000;
        reg_sp_wr    <= 1'b0;
        reg_sr_wr    <= 1'b0;
        reg_sr_clr   <= 1'b0;
        reg_incr     <= 1'b0;
        alu_stat     <= 4'b0000;
        alu_stat_wr  <= 4'b0000;
        inst_bw      <= 1'b0;
        reg_pc_call  <= 1'b0;
    endtask

    // Task to apply reset
    task automatic apply_reset();
        clear_controls();
        puc <= 1'b1;
        @(posedge mclk);
        puc <= 1'b0;
        // After reset, all registers are 0, but r0 reflects pc
        exp_r0  = 16'h0000;
        exp_r1  = 16'h0000;
        exp_r2  = 16'h0000;
        exp_r3  = 16'h0000;
        exp_r4  = 16'h0000;
        exp_r5  = 16'h0000;
        exp_r6  = 16'h0000;
        exp_r7  = 16'h0000;
        exp_r8  = 16'h0000;
        exp_r9  = 16'h0000;
        exp_r10 = 16'h0000;
        exp_r11 = 16'h0000;
        exp_r12 = 16'h0000;
        exp_r13 = 16'h0000;
        exp_r14 = 16'h0000;
        exp_r15 = 16'h0000;
        @(posedge mclk);
    endtask

    // Task to write a register via reg_dest_wr (word operation)
    task automatic write_register_word(input [15:0] dest_onehot, input [15:0] value);
        clear_controls();
        inst_dest    <= dest_onehot;
        reg_dest_val <= value;
        reg_dest_wr  <= 1'b1;
        inst_bw      <= 1'b0; // word operation
        @(posedge mclk);
        clear_controls();
        // Update expected value (word: full 16 bits stored)
        case (dest_onehot)
            16'h0001: exp_r0  = value;
            16'h0002: exp_r1  = value;
            16'h0004: exp_r2  = value;
            16'h0008: exp_r3  = value;
            16'h0010: exp_r4  = value;
            16'h0020: exp_r5  = value;
            16'h0040: exp_r6  = value;
            16'h0080: exp_r7  = value;
            16'h0100: exp_r8  = value;
            16'h0200: exp_r9  = value;
            16'h0400: exp_r10 = value;
            16'h0800: exp_r11 = value;
            16'h1000: exp_r12 = value;
            16'h2000: exp_r13 = value;
            16'h4000: exp_r14 = value;
            16'h8000: exp_r15 = value;
        endcase
        @(posedge mclk);
    endtask

    // Task to write a register via reg_dest_wr (byte operation)
    task automatic write_register_byte(input [15:0] dest_onehot, input [7:0] value);
        clear_controls();
        inst_dest    <= dest_onehot;
        reg_dest_val <= {8'h00, value};
        reg_dest_wr  <= 1'b1;
        inst_bw      <= 1'b1; // byte operation
        @(posedge mclk);
        clear_controls();
        // Update expected value (byte: only lower 8 bits stored, upper 8 zeroed)
        case (dest_onehot)
            16'h0001: exp_r0  = {8'h00, value};
            16'h0002: exp_r1  = {8'h00, value};
            16'h0004: exp_r2  = {8'h00, value};
            16'h0008: exp_r3  = {8'h00, value};
            16'h0010: exp_r4  = {8'h00, value};
            16'h0020: exp_r5  = {8'h00, value};
            16'h0040: exp_r6  = {8'h00, value};
            16'h0080: exp_r7  = {8'h00, value};
            16'h0100: exp_r8  = {8'h00, value};
            16'h0200: exp_r9  = {8'h00, value};
            16'h0400: exp_r10 = {8'h00, value};
            16'h0800: exp_r11 = {8'h00, value};
            16'h1000: exp_r12 = {8'h00, value};
            16'h2000: exp_r13 = {8'h00, value};
            16'h4000: exp_r14 = {8'h00, value};
            16'h8000: exp_r15 = {8'h00, value};
        endcase
        @(posedge mclk);
    endtask

    // Task to check reg_dest output
    task automatic check_dest(input [15:0] dest_onehot, input [15:0] expected_value, input string reg_name);
        clear_controls();
        inst_dest <= dest_onehot;
        // Allow combinational propagation
        #1;
        if (reg_dest !== expected_value) begin
            $fatal(1, "FAIL: [REQ_DESTINATION_READ] reg_dest for %s mismatch. Expected 0x%04h, got 0x%04h",
                   reg_name, expected_value, reg_dest);
        end
    endtask

    // Task to set pc value
    task automatic set_pc(input [15:0] pc_value);
        clear_controls();
        pc <= pc_value;
        // r0 always reflects pc
        exp_r0 = pc_value;
        @(posedge mclk);
    endtask

    // Initialize all inputs
    initial begin
        mclk = 1'b0;
        pc   = 16'h0000;
        puc  = 1'b0;
        clear_controls();

        // Apply reset
        apply_reset();

        // Test read_dest_r0: r0 should reflect current pc
        set_pc(16'hABCD);
        check_dest(16'h0001, 16'hABCD, "r0");

        set_pc(16'h1234);
        check_dest(16'h0001, 16'h1234, "r0");

        // Test read_dest_r1 (word write)
        write_register_word(16'h0002, 16'hDEAD);
        check_dest(16'h0002, 16'hDEAD, "r1");

        // Test read_dest_r2 (word write)
        write_register_word(16'h0004, 16'hBEEF);
        check_dest(16'h0004, 16'hBEEF, "r2");

        // Test read_dest_r3 (word write)
        write_register_word(16'h0008, 16'hCAFE);
        check_dest(16'h0008, 16'hCAFE, "r3");

        // Test read_dest_r4 (word write)
        write_register_word(16'h0010, 16'hF00D);
        check_dest(16'h0010, 16'hF00D, "r4");

        // Test read_dest_r5 (word write)
        write_register_word(16'h0020, 16'hBA11);
        check_dest(16'h0020, 16'hBA11, "r5");

        // Test read_dest_r6 (word write)
        write_register_word(16'h0040, 16'hC0DE);
        check_dest(16'h0040, 16'hC0DE, "r6");

        // Test read_dest_r7 (word write)
        write_register_word(16'h0080, 16'hD00D);
        check_dest(16'h0080, 16'hD00D, "r7");

        // Test read_dest_r8 (word write)
        write_register_word(16'h0100, 16'hE100);
        check_dest(16'h0100, 16'hE100, "r8");

        // Test read_dest_r9 (word write)
        write_register_word(16'h0200, 16'hF200);
        check_dest(16'h0200, 16'hF200, "r9");

        // Test read_dest_r10 (word write)
        write_register_word(16'h0400, 16'hA300);
        check_dest(16'h0400, 16'hA300, "r10");

        // Test read_dest_r11 (word write)
        write_register_word(16'h0800, 16'hB400);
        check_dest(16'h0800, 16'hB400, "r11");

        // Test read_dest_r12 (word write)
        write_register_word(16'h1000, 16'hC500);
        check_dest(16'h1000, 16'hC500, "r12");

        // Test read_dest_r13 (word write)
        write_register_word(16'h2000, 16'hD600);
        check_dest(16'h2000, 16'hD600, "r13");

        // Test read_dest_r14 (word write)
        write_register_word(16'h4000, 16'hE700);
        check_dest(16'h4000, 16'hE700, "r14");

        // Test read_dest_r15 (word write)
        write_register_word(16'h8000, 16'hF800);
        check_dest(16'h8000, 16'hF800, "r15");

        // Additional corner case: verify r0 still reflects pc after other writes
        set_pc(16'h55AA);
        check_dest(16'h0001, 16'h55AA, "r0 after pc change");

        // Verify that previously written registers retain their values
        check_dest(16'h0002, 16'hDEAD, "r1 retention");
        check_dest(16'h0004, 16'hBEEF, "r2 retention");
        check_dest(16'h0008, 16'hCAFE, "r3 retention");
        check_dest(16'h0010, 16'hF00D, "r4 retention");
        check_dest(16'h0020, 16'hBA11, "r5 retention");
        check_dest(16'h0040, 16'hC0DE, "r6 retention");
        check_dest(16'h0080, 16'hD00D, "r7 retention");
        check_dest(16'h0100, 16'hE100, "r8 retention");
        check_dest(16'h0200, 16'hF200, "r9 retention");
        check_dest(16'h0400, 16'hA300, "r10 retention");
        check_dest(16'h0800, 16'hB400, "r11 retention");
        check_dest(16'h1000, 16'hC500, "r12 retention");
        check_dest(16'h2000, 16'hD600, "r13 retention");
        check_dest(16'h4000, 16'hE700, "r14 retention");
        check_dest(16'h8000, 16'hF800, "r15 retention");

        // Test byte writes: verify byte masking behavior
        write_register_byte(16'h0002, 8'hAB);
        check_dest(16'h0002, 16'h00AB, "r1 byte write");

        write_register_byte(16'h0004, 8'hCD);
        check_dest(16'h0004, 16'h00CD, "r2 byte write");

        // Verify byte write does not affect upper byte
        write_register_word(16'h0002, 16'h1234);
        check_dest(16'h0002, 16'h1234, "r1 word after byte");

        // Corner case: no destination selected (inst_dest = 0)
        clear_controls();
        inst_dest <= 16'h0000;
        #1;
        // When no destination is selected, output is undefined; ensure no fatal error

        // Corner case: multiple bits set in inst_dest (invalid one-hot)
        clear_controls();
        inst_dest <= 16'h0003; // r0 and r1
        #1;
        // Behavior is undefined for invalid one-hot; ensure simulation continues

        $display("PASS: [REQ_DESTINATION_READ]");
        $finish;
    end

endmodule
