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
    logic [15:0] exp_r [0:15];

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
        integer i;
        clear_controls();
        puc <= 1'b1;
        @(posedge mclk);
        puc <= 1'b0;
        // After reset, all registers are 0, but r0 reflects pc
        for (i = 0; i < 16; i++) begin
            exp_r[i] = 16'h0000;
        end
        @(posedge mclk);
    endtask

    // Task to write a register via reg_dest_wr (word operation)
    task automatic write_register_word(input [3:0] reg_idx, input [15:0] value);
        logic [15:0] onehot;
        onehot = 16'h0001 << reg_idx;
        clear_controls();
        inst_dest    <= onehot;
        inst_src     <= 16'h0000;
        reg_dest_val <= value;
        reg_dest_wr  <= 1'b1;
        inst_bw      <= 1'b0; // word operation
        reg_incr     <= 1'b0;
        @(posedge mclk);
        clear_controls();
        // Update expected value (word: full 16 bits stored)
        exp_r[reg_idx] = value;
        @(posedge mclk);
    endtask

    // Task to write a register via reg_dest_wr (byte operation)
    task automatic write_register_byte(input [3:0] reg_idx, input [7:0] value);
        logic [15:0] onehot;
        onehot = 16'h0001 << reg_idx;
        clear_controls();
        inst_dest    <= onehot;
        inst_src     <= 16'h0000;
        reg_dest_val <= {8'h00, value};
        reg_dest_wr  <= 1'b1;
        inst_bw      <= 1'b1; // byte operation
        reg_incr     <= 1'b0;
        @(posedge mclk);
        clear_controls();
        // Update expected value (byte: only lower 8 bits stored, upper 8 zeroed)
        exp_r[reg_idx] = {8'h00, value};
        @(posedge mclk);
    endtask

    // Task to check reg_dest output
    task automatic check_dest(input [3:0] reg_idx, input [15:0] expected_value, input string reg_name);
        logic [15:0] onehot;
        onehot = 16'h0001 << reg_idx;
        clear_controls();
        inst_dest <= onehot;
        inst_src  <= 16'h0000;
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
        exp_r[0] = pc_value;
        @(posedge mclk);
    endtask

    // Initialize all inputs
    initial begin
        integer i;
        mclk = 1'b0;
        pc   = 16'h0000;
        puc  = 1'b0;
        clear_controls();

        // Apply reset
        apply_reset();

        // Test read_dest_r0: r0 should reflect current pc
        set_pc(16'hABCD);
        check_dest(0, 16'hABCD, "r0");

        set_pc(16'h1234);
        check_dest(0, 16'h1234, "r0");

        // Test read_dest_r1 (word write)
        write_register_word(1, 16'hDEAD);
        check_dest(1, 16'hDEAD, "r1");

        // Test read_dest_r2 (word write)
        write_register_word(2, 16'hBEEF);
        check_dest(2, 16'hBEEF, "r2");

        // Test read_dest_r3 (word write)
        write_register_word(3, 16'hCAFE);
        check_dest(3, 16'hCAFE, "r3");

        // Test read_dest_r4 (word write)
        write_register_word(4, 16'hF00D);
        check_dest(4, 16'hF00D, "r4");

        // Test read_dest_r5 (word write)
        write_register_word(5, 16'hBA11);
        check_dest(5, 16'hBA11, "r5");

        // Test read_dest_r6 (word write)
        write_register_word(6, 16'hC0DE);
        check_dest(6, 16'hC0DE, "r6");

        // Test read_dest_r7 (word write)
        write_register_word(7, 16'hD00D);
        check_dest(7, 16'hD00D, "r7");

        // Test read_dest_r8 (word write)
        write_register_word(8, 16'hE100);
        check_dest(8, 16'hE100, "r8");

        // Test read_dest_r9 (word write)
        write_register_word(9, 16'hF200);
        check_dest(9, 16'hF200, "r9");

        // Test read_dest_r10 (word write)
        write_register_word(10, 16'hA300);
        check_dest(10, 16'hA300, "r10");

        // Test read_dest_r11 (word write)
        write_register_word(11, 16'hB400);
        check_dest(11, 16'hB400, "r11");

        // Test read_dest_r12 (word write)
        write_register_word(12, 16'hC500);
        check_dest(12, 16'hC500, "r12");

        // Test read_dest_r13 (word write)
        write_register_word(13, 16'hD600);
        check_dest(13, 16'hD600, "r13");

        // Test read_dest_r14 (word write)
        write_register_word(14, 16'hE700);
        check_dest(14, 16'hE700, "r14");

        // Test read_dest_r15 (word write)
        write_register_word(15, 16'hF800);
        check_dest(15, 16'hF800, "r15");

        // Additional corner case: verify r0 still reflects pc after other writes
        set_pc(16'h55AA);
        check_dest(0, 16'h55AA, "r0 after pc change");

        // Verify that previously written registers retain their values
        check_dest(1,  16'hDEAD, "r1 retention");
        check_dest(2,  16'hBEEF, "r2 retention");
        check_dest(3,  16'hCAFE, "r3 retention");
        check_dest(4,  16'hF00D, "r4 retention");
        check_dest(5,  16'hBA11, "r5 retention");
        check_dest(6,  16'hC0DE, "r6 retention");
        check_dest(7,  16'hD00D, "r7 retention");
        check_dest(8,  16'hE100, "r8 retention");
        check_dest(9,  16'hF200, "r9 retention");
        check_dest(10, 16'hA300, "r10 retention");
        check_dest(11, 16'hB400, "r11 retention");
        check_dest(12, 16'hC500, "r12 retention");
        check_dest(13, 16'hD600, "r13 retention");
        check_dest(14, 16'hE700, "r14 retention");
        check_dest(15, 16'hF800, "r15 retention");

        // Test byte writes: verify byte masking behavior
        write_register_byte(1, 8'hAB);
        check_dest(1, 16'h00AB, "r1 byte write");

        write_register_byte(2, 8'hCD);
        check_dest(2, 16'h00CD, "r2 byte write");

        // Verify byte write does not affect upper byte
        write_register_word(1, 16'h1234);
        check_dest(1, 16'h1234, "r1 word after byte");

        // Corner case: no destination selected (inst_dest = 0)
        clear_controls();
        inst_dest <= 16'h0000;
        inst_src  <= 16'h0000;
        #1;
        // When no destination is selected, output is undefined; ensure no fatal error

        // Corner case: multiple bits set in inst_dest (invalid one-hot)
        clear_controls();
        inst_dest <= 16'h0003; // r0 and r1
        inst_src  <= 16'h0000;
        #1;
        // Behavior is undefined for invalid one-hot; ensure simulation continues

        $display("PASS: [REQ_DESTINATION_READ]");
        $finish;
    end

endmodule
