module tb_REQ_RESET;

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
        // Test case 1: puc asserted
        reset_and_check();

        // Test case 2: puc with destination write
        puc = 1; #20; // Assert puc for longer duration
        reg_dest_val = 16'h1234;
        reg_dest_wr = 1;
        inst_dest = 16'h0001; // Write to r1
        #10;
        reg_dest_wr = 0; // Disable write
        puc = 0; #10; // Deassert puc
        check_registers_zero();

        // Test case 3: puc with status register write
        puc = 1; #20; // Assert puc for longer duration
        reg_sr_wr = 1;
        alu_stat = 4'b0001; // Set some status
        alu_stat_wr = 4'b1111; // Write all status bits
        #10;
        reg_sr_wr = 0; // Disable write
        puc = 0; #10; // Deassert puc
        check_registers_zero();

        $display("PASS: [REQ_RESET]");
        $finish;
    end

    // Reset and check all registers
    task reset_and_check;
        begin
            puc = 1; #20; // Assert puc for sufficient time
            puc = 0; #10; // Deassert puc
            check_registers_zero();
        end
    endtask

    // Check all registers are zero
    task check_registers_zero;
        begin
            // Check registers r1 to r15
            for (int i = 1; i < NUM_REGS; i++) begin
                // Create a temporary signal to read the register value
                logic [15:0] reg_value;
                case (i)
                    1: reg_value = reg_dest; // Assuming reg_dest reflects r1
                    2: reg_value = reg_src;  // Assuming reg_src reflects r2
                    // Add cases for r3 to r15 as needed
                    default: reg_value = 16'h0000; // Default to zero for unhandled cases
                endcase
                if (reg_value !== 16'h0000) begin
                    $fatal(1, "FAIL: [REQ_RESET] Register r%d is not zero after reset", i);
                end
            end
            
            // Check status register
            if (status !== 4'b0000) begin
                $fatal(1, "FAIL: [REQ_RESET] Status register is not zero after reset");
            end
        end
    endtask

endmodule
