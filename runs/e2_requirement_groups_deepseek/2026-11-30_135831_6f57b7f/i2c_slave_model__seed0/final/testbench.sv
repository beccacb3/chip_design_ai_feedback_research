`timescale 1ns/1ps

module tb_i2c_slave_model;

  // DUT interface
  logic scl = 1;
  wire sda;
  logic sda_drive = 1'b1; // 1 = release, 0 = drive low
  assign sda = sda_drive ? 1'bz : 1'b0;

  // DUT instantiation
  i2c_slave_model #(.I2C_ADR(7'b001_0000)) dut (
    .scl(scl),
    .sda(sda)
  );

  // Testbench signals
  logic [7:0] mem_expected [0:15];
  logic [7:0] read_data;

  // Initialize expected memory
  initial begin
    for (int i = 0; i < 16; i++) mem_expected[i] = 8'h00;
  end

  // Task: generate SCL pulse (rising and falling edges)
  task scl_pulse();
    #5 scl = 0;
    #5 scl = 1;
    #5;
  endtask

  // Task: generate start condition
  task start_condition();
    sda_drive = 1'b1; // release
    #5 scl = 1;
    #5 sda_drive = 1'b0; // SDA low
    #20; // Allow DUT to detect
  endtask

  // Task: generate stop condition
  task stop_condition();
    sda_drive = 1'b0; // SDA low
    #5 scl = 1;
    #5 sda_drive = 1'b1; // SDA high
    #20; // Allow DUT to detect
  endtask

  // Task: reset DUT state to idle with sta=0, sto=0
  task reset_dut();
    // Ensure SCL is high and SDA is released
    scl = 1;
    sda_drive = 1'b1;
    #20;
    
    // Generate a start condition to clear sto
    sda_drive = 1'b0;
    #20;
    
    // Generate a stop condition to clear sta
    sda_drive = 1'b1;
    #20;
    
    // Verify reset state (after stop, sta=0, sto=1)
    if (dut.sta !== 1'b0 || dut.sto !== 1'b1) begin
      $fatal(1, "FAIL: reset_dut failed after stop, sta=%b sto=%b", dut.sta, dut.sto);
    end
    
    // Generate another start to clear sto
    sda_drive = 1'b0;
    #20;
    
    // Generate another stop to clear sta
    sda_drive = 1'b1;
    #20;
    
    // Verify both are cleared
    if (dut.sta !== 1'b0 || dut.sto !== 1'b0) begin
      $fatal(1, "FAIL: reset_dut failed to clear sta/sto, sta=%b sto=%b", dut.sta, dut.sto);
    end
    
    // Release SDA
    sda_drive = 1'b1;
    #20;
  endtask

  // Task: send a byte (MSB first)
  task send_byte(input [7:0] data);
    for (int i = 7; i >= 0; i--) begin
      sda_drive = data[i] ? 1'b1 : 1'b0;
      scl_pulse();
    end
  endtask

  // Task: release SDA (for slave to drive)
  task release_sda();
    sda_drive = 1'b1;
  endtask

  // Task: read SDA value
  task read_sda(output logic value);
    #1;
    value = sda;
  endtask

  // Task: check SDA low (ack)
  task check_ack(input string msg);
    logic val;
    read_sda(val);
    if (val !== 1'b0) begin
      $fatal(1, "FAIL: [%s] Expected ACK (SDA low), got %b", msg, val);
    end
  endtask

  // Task: check SDA high (NACK)
  task check_nack(input string msg);
    logic val;
    read_sda(val);
    if (val !== 1'b1) begin
      $fatal(1, "FAIL: [%s] Expected NACK (SDA high), got %b", msg, val);
    end
  endtask

  // Task: check internal state
  task check_state(input [2:0] expected, input string msg);
    if (dut.state !== expected) begin
      $fatal(1, "FAIL: [%s] Expected state %0d, got %0d", msg, expected, dut.state);
    end
  endtask

  // Task: check bit counter
  task check_bit_cnt(input [2:0] expected, input string msg);
    if (dut.bit_cnt !== expected) begin
      $fatal(1, "FAIL: [%s] Expected bit_cnt %0d, got %0d", msg, expected, dut.bit_cnt);
    end
  endtask

  // Task: check memory content
  task check_mem(input [3:0] addr, input [7:0] expected, input string msg);
    if (dut.mem[addr] !== expected) begin
      $fatal(1, "FAIL: [%s] mem[%0d] = %0h, expected %0h", msg, addr, dut.mem[addr], expected);
    end
  endtask

  // Task: check mem_adr
  task check_mem_adr(input [7:0] expected, input string msg);
    if (dut.mem_adr !== expected) begin
      $fatal(1, "FAIL: [%s] mem_adr = %0h, expected %0h", msg, dut.mem_adr, expected);
    end
  endtask

  // Task: check mem_do
  task check_mem_do(input [7:0] expected, input string msg);
    if (dut.mem_do !== expected) begin
      $fatal(1, "FAIL: [%s] mem_do = %0h, expected %0h", msg, dut.mem_do, expected);
    end
  endtask

  // Task: check sda_o
  task check_sda_o(input logic expected, input string msg);
    if (dut.sda_o !== expected) begin
      $fatal(1, "FAIL: [%s] sda_o = %b, expected %b", msg, dut.sda_o, expected);
    end
  endtask

  // Task: check sta/sto
  task check_sta_sto(input logic sta_exp, input logic sto_exp, input string msg);
    if (dut.sta !== sta_exp || dut.sto !== sto_exp) begin
      $fatal(1, "FAIL: [%s] sta=%b sto=%b, expected sta=%b sto=%b", msg, dut.sta, dut.sto, sta_exp, sto_exp);
    end
  endtask

  // Task: check my_adr
  task check_my_adr(input logic expected, input string msg);
    if (dut.my_adr !== expected) begin
      $fatal(1, "FAIL: [%s] my_adr = %b, expected %b", msg, dut.my_adr, expected);
    end
  endtask

  // Task: check rw
  task check_rw(input logic expected, input string msg);
    if (dut.rw !== expected) begin
      $fatal(1, "FAIL: [%s] rw = %b, expected %b", msg, dut.rw, expected);
    end
  endtask

  // Task: check sr
  task check_sr(input [7:0] expected, input string msg);
    if (dut.sr !== expected) begin
      $fatal(1, "FAIL: [%s] sr = %0h, expected %0h", msg, dut.sr, expected);
    end
  endtask

  // Task: check i2c_reset
  task check_i2c_reset(input logic expected, input string msg);
    if (dut.i2c_reset !== expected) begin
      $fatal(1, "FAIL: [%s] i2c_reset = %b, expected %b", msg, dut.i2c_reset, expected);
    end
  endtask

  // Task: check ld
  task check_ld(input logic expected, input string msg);
    if (dut.ld !== expected) begin
      $fatal(1, "FAIL: [%s] ld = %b, expected %b", msg, dut.ld, expected);
    end
  endtask

  // Task: perform a full write transaction
  task write_transaction(input [7:0] mem_addr, input [7:0] data, input string msg);
    start_condition();
    #5;
    send_byte({7'b001_0000, 1'b0}); // address + write
    #5;
    check_ack($sformatf("%s: address ack", msg));
    send_byte(mem_addr);
    #5;
    check_ack($sformatf("%s: mem addr ack", msg));
    send_byte(data);
    #5;
    check_ack($sformatf("%s: data ack", msg));
    stop_condition();
    #5;
  endtask

  // Task: perform a full read transaction
  task read_transaction(input [7:0] mem_addr, output [7:0] data, input string msg);
    logic [7:0] received;
    start_condition();
    #5;
    send_byte({7'b001_0000, 1'b1}); // address + read
    #5;
    check_ack($sformatf("%s: address ack", msg));
    send_byte(mem_addr);
    #5;
    check_ack($sformatf("%s: mem addr ack", msg));
    release_sda();
    for (int i = 7; i >= 0; i--) begin
      scl_pulse();
      #1;
      received[i] = sda;
    end
    data = received;
    sda_drive = 1'b1; // NACK
    scl_pulse();
    stop_condition();
    #5;
  endtask

  // Test cases
  initial begin
    #10;
    $display("Starting tests...");

    // ============================================================
    // [REQ_START_STOP_DETECTION] - start_detected
    // ============================================================
    begin
      reset_dut();
      scl = 1;
      sda_drive = 1'b1;
      #5;
      sda_drive = 1'b0; // start condition
      #20;
      check_sta_sto(1'b1, 1'b0, "REQ_START_STOP_DETECTION start_detected");
      check_i2c_reset(1'b1, "REQ_START_STOP_DETECTION start_detected");
      reset_dut();
    end

    // ============================================================
    // [REQ_START_STOP_DETECTION] - stop_detected
    // ============================================================
    begin
      reset_dut();
      scl = 1;
      sda_drive = 1'b0;
      #5;
      sda_drive = 1'b1; // stop condition
      #20;
      check_sta_sto(1'b0, 1'b1, "REQ_START_STOP_DETECTION stop_detected");
      check_i2c_reset(1'b1, "REQ_START_STOP_DETECTION stop_detected");
      reset_dut();
    end

    // ============================================================
    // [REQ_START_STOP_DETECTION] - low_clock_data_zero
    // ============================================================
    begin
      reset_dut();
      scl = 0;
      sda_drive = 1'b0; // SDA low while SCL low
      #20;
      check_sta_sto(1'b0, 1'b0, "REQ_START_STOP_DETECTION low_clock_data_zero");
      check_i2c_reset(1'b0, "REQ_START_STOP_DETECTION low_clock_data_zero");
      sda_drive = 1'b1;
      #5;
    end

    // ============================================================
    // [REQ_START_STOP_DETECTION] - low_clock_data_one
    // ============================================================
    begin
      reset_dut();
      scl = 0;
      sda_drive = 1'b1; // SDA high while SCL low
      #20;
      check_sta_sto(1'b0, 1'b0, "REQ_START_STOP_DETECTION low_clock_data_one");
      check_i2c_reset(1'b0, "REQ_START_STOP_DETECTION low_clock_data_one");
      #5;
    end

    // ============================================================
    // [REQ_RESET_ON_START_STOP] - start_reset
    // ============================================================
    begin
      reset_dut();
      start_condition();
      send_byte({7'b001_0000, 1'b0}); // address
      #5;
      start_condition();
      #20;
      check_state(3'b000, "REQ_RESET_ON_START_STOP start_reset");
      check_sda_o(1'b1, "REQ_RESET_ON_START_STOP start_reset");
      check_ld(1'b1, "REQ_RESET_ON_START_STOP start_reset");
      reset_dut();
    end

    // ============================================================
    // [REQ_RESET_ON_START_STOP] - stop_reset
    // ============================================================
    begin
      reset_dut();
      start_condition();
      send_byte({7'b001_0000, 1'b0}); // address
      #5;
      stop_condition();
      #20;
      check_state(3'b000, "REQ_RESET_ON_START_STOP stop_reset");
      check_sda_o(1'b1, "REQ_RESET_ON_START_STOP stop_reset");
      check_ld(1'b1, "REQ_RESET_ON_START_STOP stop_reset");
      reset_dut();
    end

    // ============================================================
    // [REQ_ADDRESS_RECOGNITION] - address_match_write
    // ============================================================
    begin
      reset_dut();
      start_condition();
      send_byte({7'b001_0000, 1'b0}); // address + write
      #20;
      check_my_adr(1'b1, "REQ_ADDRESS_RECOGNITION address_match_write");
      check_rw(1'b0, "REQ_ADDRESS_RECOGNITION address_match_write");
      check_state(3'b001, "REQ_ADDRESS_RECOGNITION address_match_write");
      check_ack("REQ_ADDRESS_RECOGNITION address_match_write");
      reset_dut();
    end

    // ============================================================
    // [REQ_ADDRESS_RECOGNITION] - address_match_read
    // ============================================================
    begin
      reset_dut();
      start_condition();
      send_byte({7'b001_0000, 1'b1}); // address + read
      #20;
      check_my_adr(1'b1, "REQ_ADDRESS_RECOGNITION address_match_read");
      check_rw(1'b1, "REQ_ADDRESS_RECOGNITION address_match_read");
      check_state(3'b001, "REQ_ADDRESS_RECOGNITION address_match_read");
      check_ack("REQ_ADDRESS_RECOGNITION address_match_read");
      reset_dut();
    end

    // ============================================================
    // [REQ_ADDRESS_RECOGNITION] - address_mismatch
    // ============================================================
    begin
      reset_dut();
      start_condition();
      send_byte({7'b001_0001, 1'b0}); // different address
      #20;
      check_my_adr(1'b0, "REQ_ADDRESS_RECOGNITION address_mismatch");
      check_state(3'b000, "REQ_ADDRESS_RECOGNITION address_mismatch");
      reset_dut();
    end

    // ============================================================
    // [REQ_READ_DATA_PRELOAD] - read_preload
    // ============================================================
    begin
      reset_dut();
      mem_expected[0] = 8'hA5;
      dut.mem[0] = 8'hA5;
      start_condition();
      send_byte({7'b001_0000, 1'b1}); // address + read
      #20;
      check_ack("REQ_READ_DATA_PRELOAD read_preload");
      send_byte(8'h00); // memory address
      #20;
      check_ack("REQ_READ_DATA_PRELOAD read_preload");
      #20;
      check_mem_do(8'hA5, "REQ_READ_DATA_PRELOAD read_preload");
      reset_dut();
    end

    // ============================================================
    // [REQ_SLAVE_ACK_STATE] - read_after_ack
    // ============================================================
    begin
      reset_dut();
      start_condition();
      send_byte({7'b001_0000, 1'b1}); // address + read
      #20;
      check_ack("REQ_SLAVE_ACK_STATE read_after_ack");
      #20;
      check_state(3'b100, "REQ_SLAVE_ACK_STATE read_after_ack");
      check_bit_cnt(3'b111, "REQ_SLAVE_ACK_STATE read_after_ack");
      reset_dut();
    end

    // ============================================================
    // [REQ_SLAVE_ACK_STATE] - write_after_ack
    // ============================================================
    begin
      reset_dut();
      start_condition();
      send_byte({7'b001_0000, 1'b0}); // address + write
      #20;
      check_ack("REQ_SLAVE_ACK_STATE write_after_ack");
      #20;
      check_state(3'b010, "REQ_SLAVE_ACK_STATE write_after_ack");
      check_bit_cnt(3'b111, "REQ_SLAVE_ACK_STATE write_after_ack");
      reset_dut();
    end

    // ============================================================
    // [REQ_MEMORY_ADDRESS_RECEPTION] - implemented_memory_address
    // ============================================================
    begin
      reset_dut();
      start_condition();
      send_byte({7'b001_0000, 1'b0}); // address + write
      #20;
      check_ack("REQ_MEMORY_ADDRESS_RECEPTION implemented_memory_address");
      send_byte(8'h05); // valid memory address
      #20;
      check_ack("REQ_MEMORY_ADDRESS_RECEPTION implemented_memory_address");
      check_mem_adr(8'h05, "REQ_MEMORY_ADDRESS_RECEPTION implemented_memory_address");
      check_state(3'b011, "REQ_MEMORY_ADDRESS_RECEPTION implemented_memory_address");
      reset_dut();
    end

    // ============================================================
    // [REQ_MEMORY_ADDRESS_RECEPTION] - acknowledged_out_of_range_address
    // ============================================================
    begin
      reset_dut();
      start_condition();
      send_byte({7'b001_0000, 1'b0}); // address + write
      #20;
      check_ack("REQ_MEMORY_ADDRESS_RECEPTION acknowledged_out_of_range_address");
      send_byte(8'h0F); // valid memory address (15)
      #20;
      check_ack("REQ_MEMORY_ADDRESS_RECEPTION acknowledged_out_of_range_address");
      check_mem_adr(8'h0F, "REQ_MEMORY_ADDRESS_RECEPTION acknowledged_out_of_range_address");
      reset_dut();
    end

    // ============================================================
    // [REQ_MEMORY_ADDRESS_RECEPTION] - rejected_address
    // ============================================================
    begin
      reset_dut();
      start_condition();
      send_byte({7'b001_0000, 1'b0}); // address + write
      #20;
      check_ack("REQ_MEMORY_ADDRESS_RECEPTION rejected_address");
      send_byte(8'h10); // out of range
      #20;
      check_nack("REQ_MEMORY_ADDRESS_RECEPTION rejected_address");
      reset_dut();
    end

    // ============================================================
    // [REQ_GMA_ACK_STATE] - gma_ack_active
    // ============================================================
    begin
      reset_dut();
      start_condition();
      send_byte({7'b001_0000, 1'b0}); // address + write
      #20;
      check_ack("REQ_GMA_ACK_STATE gma_ack_active");
      send_byte(8'h03); // memory address
      #20;
      check_ack("REQ_GMA_ACK_STATE gma_ack_active");
      #20;
      check_state(3'b100, "REQ_GMA_ACK_STATE gma_ack_active");
      check_bit_cnt(3'b111, "REQ_GMA_ACK_STATE gma_ack_active");
      reset_dut();
    end

    // ============================================================
    // [REQ_WRITE_DATA_STORAGE] - write_data_complete
    // ============================================================
    begin
      reset_dut();
      start_condition();
      send_byte({7'b001_0000, 1'b0}); // address + write
      #20;
      check_ack("REQ_WRITE_DATA_STORAGE write_data_complete");
      send_byte(8'h02); // memory address
      #20;
      check_ack("REQ_WRITE_DATA_STORAGE write_data_complete");
      send_byte(8'h3C); // data
      #20;
      check_ack("REQ_WRITE_DATA_STORAGE write_data_complete");
      check_mem(8'h02, 8'h3C, "REQ_WRITE_DATA_STORAGE write_data_complete");
      check_mem_adr(8'h03, "REQ_WRITE_DATA_STORAGE write_data_complete");
      check_state(3'b101, "REQ_WRITE_DATA_STORAGE write_data_complete");
      reset_dut();
    end

    // ============================================================
    // [REQ_WRITE_DATA_STORAGE] - write_data_in_progress
    // ============================================================
    begin
      reset_dut();
      start_condition();
      send_byte({7'b001_0000, 1'b0}); // address + write
      #20;
      check_ack("REQ_WRITE_DATA_STORAGE write_data_in_progress");
      send_byte(8'h04); // memory address
      #20;
      check_ack("REQ_WRITE_DATA_STORAGE write_data_in_progress");
      // Send partial byte (only 4 bits)
      for (int i = 7; i >= 4; i--) begin
        sda_drive = 1'b0;
        scl_pulse();
      end
      #20;
      check_state(3'b100, "REQ_WRITE_DATA_STORAGE write_data_in_progress");
      // Complete the byte
      for (int i = 3; i >= 0; i--) begin
        sda_drive = 1'b0;
        scl_pulse();
      end
      #20;
      check_ack("REQ_WRITE_DATA_STORAGE write_data_in_progress");
      check_mem(8'h04, 8'h00, "REQ_WRITE_DATA_STORAGE write_data_in_progress");
      reset_dut();
    end

    // ============================================================
    // [REQ_READ_DATA_SHIFT_OUT] - read_data_shift
    // ============================================================
    begin
      reset_dut();
      mem_expected[0] = 8'hA5;
      dut.mem[0] = 8'hA5;
      start_condition();
      send_byte({7'b001_0000, 1'b1}); // address + read
      #20;
      check_ack("REQ_READ_DATA_SHIFT_OUT read_data_shift");
      send_byte(8'h00); // memory address
      #20;
      check_ack("REQ_READ_DATA_SHIFT_OUT read_data_shift");
      release_sda();
      for (int i = 7; i >= 0; i--) begin
        scl_pulse();
        #1;
        read_data[i] = sda;
      end
      check_sr(8'hA5, "REQ_READ_DATA_SHIFT_OUT read_data_shift");
      check_mem_do(8'hA5, "REQ_READ_DATA_SHIFT_OUT read_data_shift");
      reset_dut();
    end

    // ============================================================
    // [REQ_READ_DATA_SHIFT_OUT] - read_data_complete_valid
    // ============================================================
    begin
      reset_dut();
      mem_expected[0] = 8'hA5;
      dut.mem[0] = 8'hA5;
      start_condition();
      send_byte({7'b001_0000, 1'b1}); // address + read
      #20;
      check_ack("REQ_READ_DATA_SHIFT_OUT read_data_complete_valid");
      send_byte(8'h00); // memory address
      #20;
      check_ack("REQ_READ_DATA_SHIFT_OUT read_data_complete_valid");
      release_sda();
      for (int i = 7; i >= 0; i--) begin
        scl_pulse();
        #1;
      end
      #20;
      check_state(3'b101, "REQ_READ_DATA_SHIFT_OUT read_data_complete_valid");
      check_mem_adr(8'h01, "REQ_READ_DATA_SHIFT_OUT read_data_complete_valid");
      reset_dut();
    end

    // ============================================================
    // [REQ_READ_DATA_SHIFT_OUT] - read_data_complete_invalid
    // ============================================================
    begin
      reset_dut();
      mem_expected[15] = 8'hFF;
      dut.mem[15] = 8'hFF;
      start_condition();
      send_byte({7'b001_0000, 1'b1}); // address + read
      #20;
      check_ack("REQ_READ_DATA_SHIFT_OUT read_data_complete_invalid");
      send_byte(8'h0F); // memory address 15
      #20;
      check_ack("REQ_READ_DATA_SHIFT_OUT read_data_complete_invalid");
      release_sda();
      for (int i = 7; i >= 0; i--) begin
        scl_pulse();
        #1;
      end
      #20;
      check_state(3'b101, "REQ_READ_DATA_SHIFT_OUT read_data_complete_invalid");
      check_mem_adr(8'h10, "REQ_READ_DATA_SHIFT_OUT read_data_complete_invalid");
      reset_dut();
    end

    // ============================================================
    // [REQ_DATA_ACK_STATE] - read_continue
    // ============================================================
    begin
      reset_dut();
      mem_expected[0] = 8'hA5;
      dut.mem[0] = 8'hA5;
      start_condition();
      send_byte({7'b001_0000, 1'b1}); // address + read
      #20;
      check_ack("REQ_DATA_ACK_STATE read_continue");
      send_byte(8'h00); // memory address
      #20;
      check_ack("REQ_DATA_ACK_STATE read_continue");
      release_sda();
      for (int i = 7; i >= 0; i--) begin
        scl_pulse();
        #1;
      end
      #20;
      sda_drive = 1'b0; // ACK
      scl_pulse();
      #20;
      check_state(3'b100, "REQ_DATA_ACK_STATE read_continue");
      check_bit_cnt(3'b111, "REQ_DATA_ACK_STATE read_continue");
      reset_dut();
    end

    // ============================================================
    // [REQ_DATA_ACK_STATE] - read_stop
    // ============================================================
    begin
      reset_dut();
      mem_expected[0] = 8'hA5;
      dut.mem[0] = 8'hA5;
      start_condition();
      send_byte({7'b001_0000, 1'b1}); // address + read
      #20;
      check_ack("REQ_DATA_ACK_STATE read_stop");
      send_byte(8'h00); // memory address
      #20;
      check_ack("REQ_DATA_ACK_STATE read_stop");
      release_sda();
      for (int i = 7; i >= 0; i--) begin
        scl_pulse();
        #1;
      end
      #20;
      sda_drive = 1'b1; // NACK
      scl_pulse();
      #20;
      check_state(3'b000, "REQ_DATA_ACK_STATE read_stop");
      reset_dut();
    end

    // ============================================================
    // [REQ_DATA_ACK_STATE] - write_continue
    // ============================================================
    begin
      reset_dut();
      start_condition();
      send_byte({7'b001_0000, 1'b0}); // address + write
      #20;
      check_ack("REQ_DATA_ACK_STATE write_continue");
      send_byte(8'h00); // memory address
      #20;
      check_ack("REQ_DATA_ACK_STATE write_continue");
      send_byte(8'h11); // data
      #20;
      check_ack("REQ_DATA_ACK_STATE write_continue");
      #20;
      check_state(3'b100, "REQ_DATA_ACK_STATE write_continue");
      check_bit_cnt(3'b111, "REQ_DATA_ACK_STATE write_continue");
      reset_dut();
    end

    // ============================================================
    // [REQ_SDA_OUTPUT_CONTROL] - sda_driven_low
    // ============================================================
    begin
      reset_dut();
      start_condition();
      send_byte({7'b001_0000, 1'b0}); // address + write
      #20;
      check_ack("REQ_SDA_OUTPUT_CONTROL sda_driven_low");
      check_sda_o(1'b0, "REQ_SDA_OUTPUT_CONTROL sda_driven_low");
      reset_dut();
    end

    // ============================================================
    // [REQ_SDA_OUTPUT_CONTROL] - sda_released
    // ============================================================
    begin
      reset_dut();
      start_condition();
      #20;
      check_sda_o(1'b1, "REQ_SDA_OUTPUT_CONTROL sda_released");
      reset_dut();
    end

    // ============================================================
    // Additional test: full write then read back
    // ============================================================
    begin
      reset_dut();
      write_transaction(8'h0A, 8'h5A, "full_write_read");
      read_transaction(8'h0A, read_data, "full_write_read");
      if (read_data !== 8'h5A) begin
        $fatal(1, "FAIL: [full_write_read] Read data = %0h, expected %0h", read_data, 8'h5A);
      end
    end

    // ============================================================
    // All tests passed
    // ============================================================
    $display("ALL TESTS PASSED");
    $finish;
  end

endmodule
