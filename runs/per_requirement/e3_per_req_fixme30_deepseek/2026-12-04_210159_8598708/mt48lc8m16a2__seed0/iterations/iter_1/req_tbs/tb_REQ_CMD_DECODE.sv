`timescale 1ns/1ps

module tb_REQ_CMD_DECODE;
    // DUT interface signals
    wire [15:0] Dq;  // Use wire for bidirectional port
    logic [11:0] Addr;
    logic [1:0]  Ba;
    logic        Clk;
    logic        Cke;
    logic        Cs_n;
    logic        Ras_n;
    logic        Cas_n;
    logic        We_n;
    logic [1:0]  Dqm;
    
    // DUT instantiation
    mt48lc8m16a2 dut (
        .Dq(Dq),
        .Addr(Addr),
        .Ba(Ba),
        .Clk(Clk),
        .Cke(Cke),
        .Cs_n(Cs_n),
        .Ras_n(Ras_n),
        .Cas_n(Cas_n),
        .We_n(We_n),
        .Dqm(Dqm)
    );
    
    // Clock generation
    initial begin
        Clk = 0;
        forever #5 Clk = ~Clk;
    end
    
    // Test control
    initial begin
        // Initialize signals
        Addr = 12'h0;
        Ba = 2'b0;
        Cke = 1'b1;
        Cs_n = 1'b1;
        Ras_n = 1'b1;
        Cas_n = 1'b1;
        We_n = 1'b1;
        Dqm = 2'b0;
        
        // Wait for initialization
        @(posedge Clk);
        #1;
        
        // Test all command decodes
        test_activate_command();
        test_auto_refresh_command();
        test_burst_terminate_command();
        test_load_mode_register_command();
        test_precharge_command();
        test_read_command();
        test_write_command();
        test_nop_command();
        test_chip_deselected();
        
        $display("PASS: [REQ_CMD_DECODE]");
        $finish;
    end
    
    // Task to apply command and check internal state
    task automatic check_command_decode(
        input string cmd_name,
        input logic cs_n_val,
        input logic ras_n_val,
        input logic cas_n_val,
        input logic we_n_val,
        input logic [11:0] addr_val,
        input logic [1:0] ba_val
    );
        // Apply command at negedge to avoid races
        @(negedge Clk);
        #1;
        Cs_n = cs_n_val;
        Ras_n = ras_n_val;
        Cas_n = cas_n_val;
        We_n = we_n_val;
        Addr = addr_val;
        Ba = ba_val;
        
        // Wait for command to be processed
        @(posedge Clk);
        #1;
        
        // Check internal command enables
        case (cmd_name)
            "activate": begin
                // Check that the correct bank is activated
                case (ba_val)
                    2'b00: if (dut.Act_b0 !== 1'b1) 
                        $fatal(1, "FAIL: [REQ_CMD_DECODE] Activate command not decoded for bank 0");
                    2'b01: if (dut.Act_b1 !== 1'b1) 
                        $fatal(1, "FAIL: [REQ_CMD_DECODE] Activate command not decoded for bank 1");
                    2'b10: if (dut.Act_b2 !== 1'b1) 
                        $fatal(1, "FAIL: [REQ_CMD_DECODE] Activate command not decoded for bank 2");
                    2'b11: if (dut.Act_b3 !== 1'b1) 
                        $fatal(1, "FAIL: [REQ_CMD_DECODE] Activate command not decoded for bank 3");
                endcase
            end
            "auto_refresh": begin
                // Check refresh state - Command[0] should indicate refresh
                if (dut.Command[0] !== 4'b0001) 
                    $fatal(1, "FAIL: [REQ_CMD_DECODE] Auto-refresh command not decoded correctly");
            end
            "burst_terminate": begin
                if (dut.Command[0] !== 4'b0110) 
                    $fatal(1, "FAIL: [REQ_CMD_DECODE] Burst terminate command not decoded correctly");
            end
            "load_mode_register": begin
                if (dut.Mode_reg !== addr_val) 
                    $fatal(1, "FAIL: [REQ_CMD_DECODE] Load mode register command not decoded correctly");
            end
            "precharge": begin
                // Check that the correct bank is precharged
                case (ba_val)
                    2'b00: if (dut.Pc_b0 !== 1'b1) 
                        $fatal(1, "FAIL: [REQ_CMD_DECODE] Precharge command not decoded for bank 0");
                    2'b01: if (dut.Pc_b1 !== 1'b1) 
                        $fatal(1, "FAIL: [REQ_CMD_DECODE] Precharge command not decoded for bank 1");
                    2'b10: if (dut.Pc_b2 !== 1'b1) 
                        $fatal(1, "FAIL: [REQ_CMD_DECODE] Precharge command not decoded for bank 2");
                    2'b11: if (dut.Pc_b3 !== 1'b1) 
                        $fatal(1, "FAIL: [REQ_CMD_DECODE] Precharge command not decoded for bank 3");
                endcase
            end
            "read": begin
                if (dut.Command[0] !== 4'b0101) 
                    $fatal(1, "FAIL: [REQ_CMD_DECODE] Read command not decoded correctly");
            end
            "write": begin
                if (dut.Command[0] !== 4'b0100) 
                    $fatal(1, "FAIL: [REQ_CMD_DECODE] Write command not decoded correctly");
            end
            "nop": begin
                if (dut.Command[0] !== 4'b0111) 
                    $fatal(1, "FAIL: [REQ_CMD_DECODE] NOP command not decoded correctly");
            end
            "chip_deselected": begin
                if (dut.Command[0] !== 4'b0111) 
                    $fatal(1, "FAIL: [REQ_CMD_DECODE] Chip deselected command not decoded correctly");
            end
        endcase
        
        // Reset signals
        #1;
        Cs_n = 1'b1;
        Ras_n = 1'b1;
        Cas_n = 1'b1;
        We_n = 1'b1;
        Addr = 12'h0;
        Ba = 2'b0;
    endtask
    
    // Test activate command
    task automatic test_activate_command();
        // Activate: CS_n=0, RAS_n=0, CAS_n=1, WE_n=1
        check_command_decode("activate", 1'b0, 1'b0, 1'b1, 1'b1, 12'h123, 2'b00);
        check_command_decode("activate", 1'b0, 1'b0, 1'b1, 1'b1, 12'h456, 2'b01);
        check_command_decode("activate", 1'b0, 1'b0, 1'b1, 1'b1, 12'h789, 2'b10);
        check_command_decode("activate", 1'b0, 1'b0, 1'b1, 1'b1, 12'hABC, 2'b11);
    endtask
    
    // Test auto-refresh command
    task automatic test_auto_refresh_command();
        // Auto-refresh: CS_n=0, RAS_n=0, CAS_n=0, WE_n=1
        check_command_decode("auto_refresh", 1'b0, 1'b0, 1'b0, 1'b1, 12'h000, 2'b00);
    endtask
    
    // Test burst terminate command
    task automatic test_burst_terminate_command();
        // Burst terminate: CS_n=0, RAS_n=1, CAS_n=0, WE_n=1
        check_command_decode("burst_terminate", 1'b0, 1'b1, 1'b0, 1'b1, 12'h000, 2'b00);
    endtask
    
    // Test load mode register command
    task automatic test_load_mode_register_command();
        // Load mode register: CS_n=0, RAS_n=0, CAS_n=0, WE_n=0
        check_command_decode("load_mode_register", 1'b0, 1'b0, 1'b0, 1'b0, 12'h020, 2'b00);
        check_command_decode("load_mode_register", 1'b0, 1'b0, 1'b0, 1'b0, 12'h030, 2'b00);
    endtask
    
    // Test precharge command
    task automatic test_precharge_command();
        // Precharge: CS_n=0, RAS_n=0, CAS_n=1, WE_n=0
        check_command_decode("precharge", 1'b0, 1'b0, 1'b1, 1'b0, 12'h000, 2'b00);
        check_command_decode("precharge", 1'b0, 1'b0, 1'b1, 1'b0, 12'h000, 2'b01);
        check_command_decode("precharge", 1'b0, 1'b0, 1'b1, 1'b0, 12'h000, 2'b10);
        check_command_decode("precharge", 1'b0, 1'b0, 1'b1, 1'b0, 12'h000, 2'b11);
    endtask
    
    // Test read command
    task automatic test_read_command();
        // Read: CS_n=0, RAS_n=1, CAS_n=0, WE_n=1
        check_command_decode("read", 1'b0, 1'b1, 1'b0, 1'b1, 12'h000, 2'b00);
        check_command_decode("read", 1'b0, 1'b1, 1'b0, 1'b1, 12'h100, 2'b01);
    endtask
    
    // Test write command
    task automatic test_write_command();
        // Write: CS_n=0, RAS_n=1, CAS_n=0, WE_n=0
        check_command_decode("write", 1'b0, 1'b1, 1'b0, 1'b0, 12'h000, 2'b00);
        check_command_decode("write", 1'b0, 1'b1, 1'b0, 1'b0, 12'h100, 2'b01);
    endtask
    
    // Test NOP command
    task automatic test_nop_command();
        // NOP: CS_n=0, RAS_n=1, CAS_n=1, WE_n=1
        check_command_decode("nop", 1'b0, 1'b1, 1'b1, 1'b1, 12'h000, 2'b00);
    endtask
    
    // Test chip deselected
    task automatic test_chip_deselected();
        // Chip deselected: CS_n=1 (any other signals)
        check_command_decode("chip_deselected", 1'b1, 1'b0, 1'b0, 1'b0, 12'h000, 2'b00);
        check_command_decode("chip_deselected", 1'b1, 1'b1, 1'b1, 1'b1, 12'h000, 2'b00);
    endtask

endmodule
