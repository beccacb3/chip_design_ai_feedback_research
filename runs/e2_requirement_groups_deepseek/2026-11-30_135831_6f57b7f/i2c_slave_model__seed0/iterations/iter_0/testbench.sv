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
  logic sda_sample;
  logic [7:0] mem_expected [0:15];
  logic [7:0] mem_adr_expected;
  logic [7:0] sr_expected;
  logic [2:0] bit_cnt_expected;
  logic [2:0] state_expected;
  logic sda_o_expected;
  logic sta_expected, sto_expected;
  logic my_adr_expected;
  logic [7:0] mem_do_expected;
  logic [7:0] rw_expected;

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
    #5;
  endtask

  // Task: generate stop condition
  task stop_condition();
    sda_drive = 1'b0; // SDA low
    #5 scl = 1;
    #5 sda_drive = 1'b1; // SDA high
    #5;
  endtask

  // Task: send a byte (MSB first) and return the value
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

  // Task: check internal state (for debug)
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
    // Start condition
    start_condition();
    #5;
    // Send address + write bit (0)
    send_byte({7'b001_0000, 1'b0});
    #5;
    check_ack($sformatf("%s: address ack", msg));
    // Send memory address
    send_byte(mem_addr);
    #5;
    check_ack($sformatf("%s: mem addr ack", msg));
    // Send data
    send_byte(data);
    #5;
    check_ack($sformatf("%s: data ack", msg));
    // Stop condition
    stop_condition();
    #5;
  endtask

  // Task: perform a full read transaction
  task read_transaction(input [7:0] mem_addr, output [7:0] data, input string msg);
    logic [7:0] received;
    // Start condition
    start_condition();
    #5;
    // Send address + read bit (1)
    send_byte({7'b001_0000, 1'b1});
    #5;
    check_ack($sformatf("%s: address ack", msg));
    // Send memory address
    send_byte(mem_addr);
    #5;
    check_ack($sformatf("%s: mem addr ack", msg));
    // Read data byte
    release_sda();
    for (int i = 7; i >= 0; i--) begin
      scl_pulse();
      #1;
      received[i] = sda;
    end
    data = received;
    // Master sends NACK to end read
    sda_drive = 1'b1;
    scl_pulse();
    // Stop condition
    stop_condition();
    #5;
  endtask

  // Test cases
  initial begin
    // Initialize
    #10;
    $display("Starting tests...");

    // ============================================================
    // [REQ_START_STOP_DETECTION] - start_detected
    // ============================================================
    begin
      scl = 1;
      sda_drive = 1'b1;
      #5;
      sda_drive = 1'b0; // start condition
      #5;
      check_sta_sto(1'b1, 1'b0, "REQ_START_STOP_DETECTION start_detected");
      check_i2c_reset(1'b1, "REQ_START_STOP_DETECTION start_detected");
      // Reset for next test
      stop_condition();
      #5;
    end

    // ============================================================
    // [REQ_START_STOP_DETECTION] - stop_detected
    // ============================================================
    begin
      scl = 1;
      sda_drive = 1'b0;
      #5;
      sda_drive = 1'b1; // stop condition
      #5;
      check_sta_sto(1'b0, 1'b1, "REQ_START_STOP_DETECTION stop_detected");
      check_i2c_reset(1'b1, "REQ_START_STOP_DETECTION stop_detected");
      // Reset
      start_condition();
      stop_condition();
      #5;
    end

    // ============================================================
    // [REQ_START_STOP_DETECTION] - low_clock_data_zero
    // ============================================================
    begin
      scl = 0;
      sda_drive = 1'b0; // SDA low while SCL low
      #5;
      check_sta_sto(1'b0, 1'b0, "REQ_START_STOP_DETECTION low_clock_data_zero");
      check_i2c_reset(1'b0, "REQ_START_STOP_DETECTION low_clock_data_zero");
      sda_drive = 1'b1;
      #5;
    end

    // ============================================================
    // [REQ_START_STOP_DETECTION] - low_clock_data_one
    // ============================================================
    begin
      scl = 0;
      sda_drive = 1'b1; // SDA high while SCL low
      #5;
      check_sta_sto(1'b0, 1'b0, "REQ_START_STOP_DETECTION low_clock_data_one");
      check_i2c_reset(1'b0, "REQ_START_STOP_DETECTION low_clock_data_one");
      #5;
    end

    // ============================================================
    // [REQ_RESET_ON_START_STOP] - start_reset
    // ============================================================
    begin
      // Put DUT in some state first
      start_condition();
      send_byte({7'b001_0000, 1'b0}); // address
      #5;
      // Now start condition again
      start_condition();
      #5;
      check_state(3'b000, "REQ_RESET_ON_START_STOP start_reset");
      check_sda_o(1'b1, "REQ_RESET_ON_START_STOP start_reset");
      check_ld(1'b1, "REQ_RESET_ON_START_STOP start_reset");
      stop_condition();
      #5;
    end

    // ============================================================
    // [REQ_RESET_ON_START_STOP] - stop_reset
    // ============================================================
    begin
      // Put DUT in some state
      start_condition();
      send_byte({7'b001_0000, 1'b0}); // address
      #5;
      // Now stop condition
      stop_condition();
      #5;
      check_state(3'b000, "REQ_RESET_ON_START_STOP stop_reset");
      check_sda_o(1'b1, "REQ_RESET_ON_START_STOP stop_reset");
      check_ld(1'b1, "REQ_RESET_ON_START_STOP stop_reset");
      #5;
    end

    // ============================================================
    // [REQ_ADDRESS_RECOGNITION] - address_match_write
    // ============================================================
    begin
      start_condition();
      send_byte({7'b001_0000, 1'b0}); // address + write
      #5;
      check_my_adr(1'b1, "REQ_ADDRESS_RECOGNITION address_match_write");
      check_rw(1'b0, "REQ_ADDRESS_RECOGNITION address_match_write");
      check_state(3'b001, "REQ_ADDRESS_RECOGNITION address_match_write");
      check_ack("REQ_ADDRESS_RECOGNITION address_match_write");
      stop_condition();
      #5;
    end

    // ============================================================
    // [REQ_ADDRESS_RECOGNITION] - address_match_read
    // ============================================================
    begin
      start_condition();
      send_byte({7'b001_0000, 1'b1}); // address + read
      #5;
      check_my_adr(1'b1, "REQ_ADDRESS_RECOGNITION address_match_read");
      check_rw(1'b1, "REQ_ADDRESS_RECOGNITION address_match_read");
      check_state(3'b001, "REQ_ADDRESS_RECOGNITION address_match_read");
      check_ack("REQ_ADDRESS_RECOGNITION address_match_read");
      stop_condition();
      #5;
    end

    // ============================================================
    // [REQ_ADDRESS_RECOGNITION] - address_mismatch
    // ============================================================
    begin
      start_condition();
      send_byte({7'b001_0001, 1'b0}); // different address
      #5;
      check_my_adr(1'b0, "REQ_ADDRESS_RECOGNITION address_mismatch");
      check_state(3'b000, "REQ_ADDRESS_RECOGNITION address_mismatch");
      stop_condition();
      #5;
    end

    // ============================================================
    // [REQ_READ_DATA_PRELOAD] - read_preload
    // ============================================================
    begin
      // Setup memory
      mem_expected[0] = 8'hA5;
      dut.mem[0] = 8'hA5;
      start_condition();
      send_byte({7'b001_0000, 1'b1}); // address + read
      #5;
      check_ack("REQ_READ_DATA_PRELOAD read_preload");
      send_byte(8'h00); // memory address
      #5;
      check_ack("REQ_READ_DATA_PRELOAD read_preload");
      // After gma_ack, mem_do should be preloaded
      #5;
      check_mem_do(8'hA5, "REQ_READ_DATA_PRELOAD read_preload");
      stop_condition();
      #5;
    end

    // ============================================================
    // [REQ_SLAVE_ACK_STATE] - read_after_ack
    // ============================================================
    begin
      start_condition();
      send_byte({7'b001_0000, 1'b1}); // address + read
      #5;
      check_ack("REQ_SLAVE_ACK_STATE read_after_ack");
      // After ack, should go to data state
      #5;
      check_state(3'b100, "REQ_SLAVE_ACK_STATE read_after_ack");
      check_bit_cnt(3'b111, "REQ_SLAVE_ACK_STATE read_after_ack");
      stop_condition();
      #5;
    end

    // ============================================================
    // [REQ_SLAVE_ACK_STATE] - write_after_ack
    // ============================================================
    begin
      start_condition();
      send_byte({7'b001_0000, 1'b0}); // address + write
      #5;
      check_ack("REQ_SLAVE_ACK_STATE write_after_ack");
      // After ack, should go to get_mem_adr state
      #5;
      check_state(3'b010, "REQ_SLAVE_ACK_STATE write_after_ack");
      check_bit_cnt(3'b111, "REQ_SLAVE_ACK_STATE write_after_ack");
      stop_condition();
      #5;
    end

    // ============================================================
    // [REQ_MEMORY_ADDRESS_RECEPTION] - implemented_memory_address
    // ============================================================
    begin
      start_condition();
      send_byte({7'b001_0000, 1'b0}); // address + write
      #5;
      check_ack("REQ_MEMORY_ADDRESS_RECEPTION implemented_memory_address");
      send_byte(8'h05); // valid memory address
      #5;
      check_ack("REQ_MEMORY_ADDRESS_RECEPTION implemented_memory_address");
      check_mem_adr(8'h05, "REQ_MEMORY_ADDRESS_RECEPTION implemented_memory_address");
      check_state(3'b011, "REQ_MEMORY_ADDRESS_RECEPTION implemented_memory_address");
      stop_condition();
      #5;
    end

    // ============================================================
    // [REQ_MEMORY_ADDRESS_RECEPTION] - acknowledged_out_of_range_address
    // ============================================================
    begin
      start_condition();
      send_byte({7'b001_0000, 1'b0}); // address + write
      #5;
      check_ack("REQ_MEMORY_ADDRESS_RECEPTION acknowledged_out_of_range_address");
      send_byte(8'h0F); // valid memory address (15)
      #5;
      check_ack("REQ_MEMORY_ADDRESS_RECEPTION acknowledged_out_of_range_address");
      check_mem_adr(8'h0F, "REQ_MEMORY_ADDRESS_RECEPTION acknowledged_out_of_range_address");
      stop_condition();
      #5;
    end

    // ============================================================
    // [REQ_MEMORY_ADDRESS_RECEPTION] - rejected_address
    // ============================================================
    begin
      start_condition();
      send_byte({7'b001_0000, 1'b0}); // address + write
      #5;
      check_ack("REQ_MEMORY_ADDRESS_RECEPTION rejected_address");
      send_byte(8'h10); // out of range
      #5;
      check_nack("REQ_MEMORY_ADDRESS_RECEPTION rejected_address");
      stop_condition();
      #5;
    end

    // ============================================================
    // [REQ_GMA_ACK_STATE] - gma_ack_active
    // ============================================================
    begin
      start_condition();
      send_byte({7'b001_0000, 1'b0}); // address + write
      #5;
      check_ack("REQ_GMA_ACK_STATE gma_ack_active");
      send_byte(8'h03); // memory address
      #5;
      check_ack("REQ_GMA_ACK_STATE gma_ack_active");
      // After gma_ack, should go to data state
      #5;
      check_state(3'b100, "REQ_GMA_ACK_STATE gma_ack_active");
      check_bit_cnt(3'b111, "REQ_GMA_ACK_STATE gma_ack_active");
      stop_condition();
      #5;
    end

    // ============================================================
    // [REQ_WRITE_DATA_STORAGE] - write_data_complete
    // ============================================================
    begin
      start_condition();
      send_byte({7'b001_0000, 1'b0}); // address + write
      #5;
      check_ack("REQ_WRITE_DATA_STORAGE write_data_complete");
      send_byte(8'h02); // memory address
      #5;
      check_ack("REQ_WRITE_DATA_STORAGE write_data_complete");
      send_byte(8'h3C); // data
      #5;
      check_ack("REQ_WRITE_DATA_STORAGE write_data_complete");
      check_mem(8'h02, 8'h3C, "REQ_WRITE_DATA_STORAGE write_data_complete");
      check_mem_adr(8'h03, "REQ_WRITE_DATA_STORAGE write_data_complete");
      check_state(3'b101, "REQ_WRITE_DATA_STORAGE write_data_complete");
      stop_condition();
      #5;
    end

    // ============================================================
    // [REQ_WRITE_DATA_STORAGE] - write_data_in_progress
    // ============================================================
    begin
      start_condition();
      send_byte({7'b001_0000, 1'b0}); // address + write
      #5;
      check_ack("REQ_WRITE_DATA_STORAGE write_data_in_progress");
      send_byte(8'h04); // memory address
      #5;
      check_ack("REQ_WRITE_DATA_STORAGE write_data_in_progress");
      // Send partial byte (only 4 bits)
      for (int i = 7; i >= 4; i--) begin
        sda_drive = 1'b0;
        scl_pulse();
      end
      #5;
      // Should still be in data state
      check_state(3'b100, "REQ_WRITE_DATA_STORAGE write_data_in_progress");
      // Complete the byte
      for (int i = 3; i >= 0; i--) begin
        sda_drive = 1'b0;
        scl_pulse();
      end
      #5;
      check_ack("REQ_WRITE_DATA_STORAGE write_data_in_progress");
      check_mem(8'h04, 8'h00, "REQ_WRITE_DATA_STORAGE write_data_in_progress");
      stop_condition();
      #5;
    end

    // ============================================================
    // [REQ_READ_DATA_SHIFT_OUT] - read_data_shift
    // ============================================================
    begin
      // Setup memory
      mem_expected[0] = 8'hA5;
      dut.mem[0] = 8'hA5;
      start_condition();
      send_byte({7'b001_0000, 1'b1}); // address + read
      #5;
      check_ack("REQ_READ_DATA_SHIFT_OUT read_data_shift");
      send_byte(8'h00); // memory address
      #5;
      check_ack("REQ_READ_DATA_SHIFT_OUT read_data_shift");
      // Read data
      release_sda();
      logic [7:0] read_data;
      for (int i = 7; i >= 0; i--) begin
        scl_pulse();
        #1;
        read_data[i] = sda;
      end
      check_sr(8'hA5, "REQ_READ_DATA_SHIFT_OUT read_data_shift");
      check_mem_do(8'hA5, "REQ_READ_DATA_SHIFT_OUT read_data_shift");
      stop_condition();
      #5;
    end

    // ============================================================
    // [REQ_READ_DATA_SHIFT_OUT] - read_data_complete_valid
    // ============================================================
    begin
      // Setup memory
      mem_expected[0] = 8'hA5;
      dut.mem[0] = 8'hA5;
      start_condition();
      send_byte({7'b001_0000, 1'b1}); // address + read
      #5;
      check_ack("REQ_READ_DATA_SHIFT_OUT read_data_complete_valid");
      send_byte(8'h00); // memory address
      #5;
      check_ack("REQ_READ_DATA_SHIFT_OUT read_data_complete_valid");
      // Read data
      release_sda();
      for (int i = 7; i >= 0; i--) begin
        scl_pulse();
        #1;
      end
      #5;
      check_state(3'b101, "REQ_READ_DATA_SHIFT_OUT read_data_complete_valid");
      check_mem_adr(8'h01, "REQ_READ_DATA_SHIFT_OUT read_data_complete_valid");
      stop_condition();
      #5;
    end

    // ============================================================
    // [REQ_READ_DATA_SHIFT_OUT] - read_data_complete_invalid
    // ============================================================
    begin
      // Setup memory at address 15
      mem_expected[15] = 8'hFF;
      dut.mem[15] = 8'hFF;
      start_condition();
      send_byte({7'b001_0000, 1'b1}); // address + read
      #5;
      check_ack("REQ_READ_DATA_SHIFT_OUT read_data_complete_invalid");
      send_byte(8'h0F); // memory address 15
      #5;
      check_ack("REQ_READ_DATA_SHIFT_OUT read_data_complete_invalid");
      // Read data
      release_sda();
      for (int i = 7; i >= 0; i--) begin
        scl_pulse();
        #1;
      end
      #5;
      check_state(3'b101, "REQ_READ_DATA_SHIFT_OUT read_data_complete_invalid");
      check_mem_adr(8'h10, "REQ_READ_DATA_SHIFT_OUT read_data_complete_invalid");
      stop_condition();
      #5;
    end

    // ============================================================
    // [REQ_DATA_ACK_STATE] - read_continue
    // ============================================================
    begin
      // Setup memory
      mem_expected[0] = 8'hA5;
      dut.mem[0] = 8'hA5;
      start_condition();
      send_byte({7'b001_0000, 1'b1}); // address + read
      #5;
      check_ack("REQ_DATA_ACK_STATE read_continue");
      send_byte(8'h00); // memory address
      #5;
      check_ack("REQ_DATA_ACK_STATE read_continue");
      // Read data
      release_sda();
      for (int i = 7; i >= 0; i--) begin
        scl_pulse();
        #1;
      end
      #5;
      // Master sends ACK (SDA low)
      sda_drive = 1'b0;
      scl_pulse();
      #5;
      check_state(3'b100, "REQ_DATA_ACK_STATE read_continue");
      check_bit_cnt(3'b111, "REQ_DATA_ACK_STATE read_continue");
      stop_condition();
      #5;
    end

    // ============================================================
    // [REQ_DATA_ACK_STATE] - read_stop
    // ============================================================
    begin
      // Setup memory
      mem_expected[0] = 8'hA5;
      dut.mem[0] = 8'hA5;
      start_condition();
      send_byte({7'b001_0000, 1'b1}); // address + read
      #5;
      check_ack("REQ_DATA_ACK_STATE read_stop");
      send_byte(8'h00); // memory address
      #5;
      check_ack("REQ_DATA_ACK_STATE read_stop");
      // Read data
      release_sda();
      for (int i = 7; i >= 0; i--) begin
        scl_pulse();
        #1;
      end
      #5;
      // Master sends NACK (SDA high)
      sda_drive = 1'b1;
      scl_pulse();
      #5;
      check_state(3'b000, "REQ_DATA_ACK_STATE read_stop");
      stop_condition();
      #5;
    end

    // ============================================================
    // [REQ_DATA_ACK_STATE] - write_continue
    // ============================================================
    begin
      start_condition();
      send_byte({7'b001_0000, 1'b0}); // address + write
      #5;
      check_ack("REQ_DATA_ACK_STATE write_continue");
      send_byte(8'h00); // memory address
      #5;
      check_ack("REQ_DATA_ACK_STATE write_continue");
      send_byte(8'h11); // data
      #5;
      check_ack("REQ_DATA_ACK_STATE write_continue");
      // After data ack, should go back to data state
      #5;
      check_state(3'b100, "REQ_DATA_ACK_STATE write_continue");
      check_bit_cnt(3'b111, "REQ_DATA_ACK_STATE write_continue");
      stop_condition();
      #5;
    end

    // ============================================================
    // [REQ_SDA_OUTPUT_CONTROL] - sda_driven_low
    // ============================================================
    begin
      start_condition();
      send_byte({7'b001_0000, 1'b0}); // address + write
      #5;
      check_ack("REQ_SDA_OUTPUT_CONTROL sda_driven_low");
      check_sda_o(1'b0, "REQ_SDA_OUTPUT_CONTROL sda_driven_low");
      stop_condition();
      #5;
    end

    // ============================================================
    // [REQ_SDA_OUTPUT_CONTROL] - sda_released
    // ============================================================
    begin
      start_condition();
      #5;
      check_sda_o(1'b1, "REQ_SDA_OUTPUT_CONTROL sda_released");
      stop_condition();
      #5;
    end

    // ============================================================
    // Additional test: full write then read back
    // ============================================================
    begin
      logic [7:0] read_data;
      // Write 0x5A to address 0x0A
      write_transaction(8'h0A, 8'h5A, "full_write_read");
      // Read back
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
