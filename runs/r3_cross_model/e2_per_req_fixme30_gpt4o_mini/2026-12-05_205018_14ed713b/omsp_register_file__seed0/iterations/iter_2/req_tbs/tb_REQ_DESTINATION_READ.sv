module tb_REQ_DESTINATION_READ;

    // Parameters
    localparam NUM_REGS = 16;
    
    // DUT Signals
    logic cpuoff;
    logic gie;
    logic oscoff;
    logic [15:0] pc_sw;
    logic pc_sw_wr;
    logic [15:0] reg_dest;
    logic [15:0] reg_src;
    logic scg1;
    logic [3:0] status;
    logic [3:0] alu_stat;
    logic [3:0] alu_stat_wr;
    logic inst_bw;
    logic [15:0] inst_dest;
    logic [15:0] inst_src;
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

    // DUT Instance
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

    // Clock Generation
    initial begin
        mclk = 0;
        forever #5 mclk = ~mclk; // 100MHz clock
    end

    // Test Procedure
    initial begin
        // Reset DUT
        puc = 1;
        #10;
        puc = 0;
        #10;

        // Initialize PC and registers
        pc = 16'hABCD; // Set PC to a known value
        reg_dest_val = 16'h0000;
        reg_dest_wr = 0;
        reg_sp_val = 16'h0000;
        reg_sp_wr = 0;
        reg_sr_wr = 0;
        reg_sr_clr = 0;
        reg_incr = 0;

        // Check r0 reflects pc value
        inst_dest = 16'b0000_0001; // Select r0
        #10; // Wait for the read to settle
        if (reg_dest !== pc) begin
            $fatal(1, "FAIL: [REQ_DESTINATION_READ] Expected reg_dest to reflect pc value %h but got %h for register r0", pc, reg_dest);
        end

        // Test each destination register
        for (int i = 1; i < NUM_REGS; i++) begin
            // Set inst_dest to one-hot encoding
            inst_dest = 16'b1 << i;

            // Write to the register
            reg_dest_val = 16'hABCD; // Arbitrary test value
            reg_dest_wr = 1;
            #10; // Wait for the write to settle
            reg_dest_wr = 0;
            #10; // Additional wait for the read to settle

            // Read back the value
            if (reg_dest !== reg_dest_val) begin
                $fatal(1, "FAIL: [REQ_DESTINATION_READ] Expected reg_dest to be %h but got %h for register r%d", reg_dest_val, reg_dest, i);
            end
        end

        // Additional checks for other registers
        // Check r2 (status register)
        inst_dest = 16'b0000_0010; // Select r2
        reg_dest_val = 16'h1234; // Arbitrary value
        reg_dest_wr = 1;
        #10;
        reg_dest_wr = 0;
        #10; // Wait for the read to settle
        if (reg_dest !== reg_dest_val) begin
            $fatal(1, "FAIL: [REQ_DESTINATION_READ] Expected reg_dest to be %h but got %h for register r2", reg_dest_val, reg_dest);
        end

        // Check r15 (last general-purpose register)
        inst_dest = 16'b1000_0000; // Select r15
        reg_dest_val = 16'h5678; // Arbitrary value
        reg_dest_wr = 1;
        #10;
        reg_dest_wr = 0;
        #10; // Wait for the read to settle
        if (reg_dest !== reg_dest_val) begin
            $fatal(1, "FAIL: [REQ_DESTINATION_READ] Expected reg_dest to be %h but got %h for register r15", reg_dest_val, reg_dest);
        end

        // Final success message
        $display("PASS: [REQ_DESTINATION_READ]");
        $finish;
    end

endmodule
