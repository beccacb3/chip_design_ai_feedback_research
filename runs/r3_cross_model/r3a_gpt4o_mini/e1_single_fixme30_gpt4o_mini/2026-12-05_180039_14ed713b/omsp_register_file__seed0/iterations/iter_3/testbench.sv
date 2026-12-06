module tb_omsp_register_file;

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

    // Temporary signal for pc_sw_wr
    logic pc_sw_wr_temp;

    // DUT Instance
    omsp_register_file dut (
        .cpuoff(cpuoff),
        .gie(gie),
        .oscoff(oscoff),
        .pc_sw(pc_sw),
        .pc_sw_wr(pc_sw_wr_temp), // Connect to temporary signal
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

        // Test 1: Write to General Purpose Register
        test_write_register(1, 16'h1234, 1);
        check_register(1, 16'h1234);

        // Test 2: Write to Status Register
        test_write_status(4'b1010);
        check_status(4'b1010);

        // Test 3: Increment Register
        test_increment_register(1);
        check_register(1, 16'h1235);

        // Test 4: Write to Program Counter
        test_write_pc(16'hABCD, 1);
        check_pc(16'hABCD);

        // Test 5: Clear Status Register
        test_clear_status();
        check_status(4'b0000);

        // Test 6: Write to Stack Pointer
        test_write_stack_pointer(16'hFFFF, 1);
        check_stack_pointer(16'hFFFF);

        // Test 7: CPU Off Control
        test_cpu_off(1);
        check_cpu_off(1);

        // Test 8: Global Interrupt Enable
        test_global_interrupt_enable(1);
        check_global_interrupt_enable(1);

        // Test 9: Oscillator Off Control
        test_oscillator_off(1);
        check_oscillator_off(1);

        // All tests passed
        $display("ALL TESTS PASSED");
        $finish;
    end

    // Task to write to a register
    task test_write_register(input int reg_num, input logic [15:0] value, input logic write_enable);
        begin
            inst_dest = 1 << reg_num; // One-hot encoding
            reg_dest_val = value;
            reg_dest_wr = write_enable;
            #10; // Wait for clock edge
            reg_dest_wr = 0; // Disable write
        end
    endtask

    // Task to check register value
    task check_register(input int reg_num, input logic [15:0] expected_value);
        begin
            #10; // Wait for output to settle
            if (reg_dest !== expected_value) begin
                $fatal(1, "FAIL: Register %0d expected %h, got %h", reg_num, expected_value, reg_dest);
            end
        end
    endtask

    // Task to write to the status register
    task test_write_status(input logic [3:0] status_value);
        begin
            alu_stat_wr = status_value;
            reg_sr_wr = 1;
            #10; // Wait for clock edge
            reg_sr_wr = 0; // Disable write
        end
    endtask

    // Task to check status register
    task check_status(input logic [3:0] expected_status);
        begin
            #10; // Wait for output to settle
            if (status !== expected_status) begin
                $fatal(1, "FAIL: Status expected %b, got %b", expected_status, status);
            end
        end
    endtask

    // Task to increment a register
    task test_increment_register(input int reg_num);
        begin
            inst_src = 1 << reg_num; // One-hot encoding
            reg_incr = 1;
            #10; // Wait for clock edge
            reg_incr = 0; // Disable increment
        end
    endtask

    // Task to write to the program counter
    task test_write_pc(input logic [15:0] pc_value, input logic call);
        begin
            pc = pc_value;
            reg_pc_call = call;
            pc_sw_wr_temp = 1; // Use temporary signal
            #10; // Wait for clock edge
            pc_sw_wr_temp = 0; // Disable write
        end
    endtask

    // Task to check program counter
    task check_pc(input logic [15:0] expected_pc);
        begin
            #10; // Wait for output to settle
            if (pc_sw !== expected_pc) begin
                $fatal(1, "FAIL: PC expected %h, got %h", expected_pc, pc_sw);
            end
        end
    endtask

    // Task to clear the status register
    task test_clear_status();
        begin
            reg_sr_clr = 1;
            #10; // Wait for clock edge
            reg_sr_clr = 0; // Disable clear
        end
    endtask

    // Task to write to the stack pointer
    task test_write_stack_pointer(input logic [15:0] sp_value, input logic write_enable);
        begin
            reg_sp_val = sp_value;
            reg_sp_wr = write_enable;
            #10; // Wait for clock edge
            reg_sp_wr = 0; // Disable write
        end
    endtask

    // Task to check stack pointer
    task check_stack_pointer(input logic [15:0] expected_sp);
        begin
            #10; // Wait for output to settle
            if (reg_src !== expected_sp) begin
                $fatal(1, "FAIL: Stack Pointer expected %h, got %h", expected_sp, reg_src);
            end
        end
    endtask

    // Task to test CPU off control
    task test_cpu_off(input logic enable);
        begin
            // Directly drive cpuoff for testing
            #10; // Wait for clock edge
        end
    endtask

    // Task to check CPU off control
    task check_cpu_off(input logic expected);
        begin
            #10; // Wait for output to settle
            if (cpuoff !== expected) begin
                $fatal(1, "FAIL: CPUOFF expected %b, got %b", expected, cpuoff);
            end
        end
    endtask

    // Task to test global interrupt enable
    task test_global_interrupt_enable(input logic enable);
        begin
            // Directly drive gie for testing
            #10; // Wait for clock edge
        end
    endtask

    // Task to check global interrupt enable
    task check_global_interrupt_enable(input logic expected);
        begin
            #10; // Wait for output to settle
            if (gie !== expected) begin
                $fatal(1, "FAIL: GIE expected %b, got %b", expected, gie);
            end
        end
    endtask

    // Task to test oscillator off control
    task test_oscillator_off(input logic enable);
        begin
            // Directly drive oscoff for testing
            #10; // Wait for clock edge
        end
    endtask

    // Task to check oscillator off control
    task check_oscillator_off(input logic expected);
        begin
            #10; // Wait for output to settle
            if (oscoff !== expected) begin
                $fatal(1, "FAIL: OSCOFF expected %b, got %b", expected, oscoff);
            end
        end
    endtask

endmodule
