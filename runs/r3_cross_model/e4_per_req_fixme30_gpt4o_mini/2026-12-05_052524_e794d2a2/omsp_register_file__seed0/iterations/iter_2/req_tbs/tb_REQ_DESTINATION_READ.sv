module tb_REQ_DESTINATION_READ;

    // Parameters
    localparam NUM_REGS = 16;
    
    // DUT signals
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

    // DUT instance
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
        forever #5 mclk = ~mclk; // 100MHz clock
    end

    // Test procedure
    initial begin
        // Reset DUT
        puc = 1;
        #10;
        puc = 0;

        // Initialize registers
        reg_dest_val = 16'h0000;
        reg_dest_wr = 0;
        reg_sp_val = 16'h0000;
        reg_sp_wr = 0;
        reg_sr_wr = 0;
        reg_sr_clr = 0;
        reg_incr = 0;
        pc = 16'h0000;
        inst_bw = 0; // Assume word operations for simplicity

        // Test each destination register
        for (int i = 0; i < NUM_REGS; i++) begin
            // Set inst_dest to one-hot encoding
            inst_dest = 16'b1 << i;

            // Write a value to the destination register
            reg_dest_val = 16'hA5A5; // Example value
            reg_dest_wr = 1;
            #10; // Wait for the write to settle
            reg_dest_wr = 0;

            // Allow time for the DUT to process the write
            #10;

            // Sample outputs after the clock edge
            @(posedge mclk);
            #1; // Small delay to ensure output is stable

            // Check the value of reg_dest
            if (i == 0) begin
                // r0 should reflect the current pc value
                if (reg_dest !== pc) begin
                    $fatal(1, "FAIL: [REQ_DESTINATION_READ] Expected r0 to be equal to pc value.");
                end
            end else begin
                // Check if reg_dest matches the written value
                if (reg_dest !== reg_dest_val) begin
                    $fatal(1, "FAIL: [REQ_DESTINATION_READ] Expected r%d to be equal to written value.", i);
                end
            end

            // Reset the register for the next iteration
            reg_dest_val = 16'h0000; // Reset value
            reg_dest_wr = 1;
            #10; // Wait for the write to settle
            reg_dest_wr = 0;
        end

        // If all checks pass
        $display("PASS: [REQ_DESTINATION_READ]");
        $finish;
    end

endmodule
